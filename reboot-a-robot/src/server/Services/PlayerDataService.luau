--!strict
--[[
	PlayerDataService
	Loads, holds and saves player profiles.

	Safety rules
	  * Session lock: the saved record is { data, lock = { job, t } }. A
	    server only loads a profile if no other live server holds the lock
	    (locks older than SessionLockTimeout are treated as abandoned). It only
	    saves while it still owns the lock.
	  * A profile that could not be loaded is never replaced with blank data.
	    The player is kicked with an explanation instead, and nothing is saved.
	  * Every write goes through UpdateAsync with retries and backoff.
	  * Saves on autosave, PlayerRemoving and BindToClose; the lock is released
	    on leave so the next server can load immediately.
	  * Data is migrated (ProfileSchema.migrate) and sanitised on load. A save
	    from a newer schema is refused and left untouched.
	  * In Studio a mock in-memory store is used unless disabled in GameConfig;
	    with real DataStores, Studio uses the separate development store.
]]

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)
local ProfileSchema = require(Shared.Systems.ProfileSchema)
local Signal = require(Shared.Utilities.Signal)

local PlayerDataService = {}

PlayerDataService.Loaded = Signal.new() -- (player, profile)
PlayerDataService.Releasing = Signal.new() -- (player, profile) before the final save

local registry: any
local cfg = GameConfig.Persistence
local SESSION_ID = if game.JobId ~= "" then game.JobId else HttpService:GenerateGUID(false)

type Entry = { data: any, ownsLock: boolean, saving: boolean }
local entries: { [Player]: Entry } = {}
local loading: { [Player]: boolean } = {}
local store: any

-- Mock store with the same UpdateAsync contract, for Studio testing.
local MockStore = {}
MockStore.__index = MockStore
function MockStore.new()
	return setmetatable({ records = {} }, MockStore)
end
function MockStore:UpdateAsync(key: string, fn: (any) -> any)
	local current = self.records[key]
	local copy = if current then HttpService:JSONDecode(HttpService:JSONEncode(current)) else nil
	local result = fn(copy)
	if result ~= nil then
		self.records[key] = HttpService:JSONDecode(HttpService:JSONEncode(result))
	end
	return result
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function now(): number
	return os.time()
end

-- Calls fn with retries and exponential backoff. Returns ok, result.
local function retry(attempts: number, fn: () -> any): (boolean, any)
	local delay = 1
	local lastErr: any = nil
	for attempt = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = result
		warn(("[Data] attempt %d/%d failed: %s"):format(attempt, attempts, tostring(result)))
		if attempt < attempts then
			task.wait(delay)
			delay = math.min(delay * 2, 16)
		end
	end
	return false, lastErr
end

function PlayerDataService.Init(r: any)
	registry = r
	if RunService:IsStudio() and cfg.UseMockDataInStudio then
		store = MockStore.new()
		print("[Data] Studio mock data mode: profiles are kept in memory only.")
	else
		local name = if RunService:IsStudio() then cfg.DevStoreName else cfg.StoreName
		store = DataStoreService:GetDataStore(name)
	end
end

function PlayerDataService.get(player: Player): any?
	local e = entries[player]
	return if e then e.data else nil
end

function PlayerDataService.all(): { [Player]: any }
	local out = {}
	for p, e in entries do
		out[p] = e.data
	end
	return out
end

local function kick(player: Player, message: string)
	if player.Parent then
		player:Kick(message)
	end
end

local function load(player: Player)
	if loading[player] or entries[player] then
		return
	end
	loading[player] = true
	local key = keyFor(player)
	local loaded: any = nil
	local failure: string? = nil

	for attempt = 1, cfg.LoadAttempts do
		local lockedBy: string? = nil
		local ok, err = retry(2, function()
			return store:UpdateAsync(key, function(record: any)
				lockedBy = nil
				failure = nil
				local t = now()
				if record ~= nil and type(record) ~= "table" then
					failure = "corrupt"
					return nil
				end
				if record and record.lock and record.lock.job ~= SESSION_ID and t - (record.lock.t or 0) < cfg.SessionLockTimeout then
					lockedBy = record.lock.job
					return nil -- another server is still using this profile
				end
				local data
				if record and record.data ~= nil then
					local migrated, reason = ProfileSchema.migrate(record.data, t)
					if not migrated then
						failure = reason
						return nil -- leave the record exactly as it is
					end
					data = ProfileSchema.sanitize(migrated, t)
				else
					data = ProfileSchema.new(t)
				end
				loaded = data
				return { data = data, lock = { job = SESSION_ID, t = t } }
			end)
		end)
		if not ok then
			failure = "datastore_error: " .. tostring(err)
			break
		end
		if loaded or failure then
			break
		end
		if lockedBy and attempt < cfg.LoadAttempts then
			task.wait(3 * attempt) -- the previous server is probably still saving
		end
	end

	loading[player] = nil
	if not player.Parent then
		-- left while loading: release the lock we may have taken
		if loaded then
			task.spawn(function()
				retry(cfg.SaveAttempts, function()
					return store:UpdateAsync(key, function(record: any)
						if record and record.lock and record.lock.job == SESSION_ID then
							record.lock = nil
							return record
						end
						return nil
					end)
				end)
			end)
		end
		return
	end
	if not loaded then
		warn(("[Data] could not load %d: %s"):format(player.UserId, tostring(failure or "locked")))
		if failure == "newer_schema" then
			kick(player, "Reboot a Robot! was updated. Please rejoin to get the latest version.")
		else
			kick(player, "Your workshop could not be loaded safely, so nothing was changed. Please rejoin in a minute.")
		end
		return
	end
	entries[player] = { data = loaded, ownsLock = true, saving = false }
	PlayerDataService.Loaded:Fire(player, loaded)
end

-- Saves the profile. With release = true the session lock is cleared.
function PlayerDataService.save(player: Player, release: boolean): boolean
	local e = entries[player]
	if not e or not e.ownsLock then
		return false -- never write a profile this server did not load
	end
	while e.saving do
		task.wait(0.1)
	end
	e.saving = true
	local data = e.data
	local lostLock = false
	local ok = retry(cfg.SaveAttempts, function()
		return store:UpdateAsync(keyFor(player), function(record: any)
			lostLock = false
			if record and record.lock and record.lock.job ~= SESSION_ID then
				lostLock = true
				return nil -- another server took over; do not overwrite it
			end
			return { data = data, lock = if release then nil else { job = SESSION_ID, t = now() } }
		end)
	end)
	e.saving = false
	if lostLock then
		e.ownsLock = false
		warn(("[Data] lost session lock for %d; further saves disabled"):format(player.UserId))
		kick(player, "Your workshop was opened in another server.")
		return false
	end
	return ok
end

local function release(player: Player)
	local e = entries[player]
	if not e then
		return
	end
	PlayerDataService.Releasing:Fire(player, e.data)
	PlayerDataService.save(player, true)
	entries[player] = nil
end

-- Studio only: wipe the profile and reload it.
function PlayerDataService.resetForDev(player: Player)
	if not GameConfig.devToolsEnabled() then
		return
	end
	local e = entries[player]
	if e then
		e.data = ProfileSchema.new(now())
		PlayerDataService.save(player, false)
		player:LoadCharacter()
		PlayerDataService.Loaded:Fire(player, e.data)
	end
end

function PlayerDataService.Start()
	Players.PlayerAdded:Connect(function(player)
		task.defer(load, player) -- let other services connect to Loaded first
	end)
	for _, p in Players:GetPlayers() do
		task.defer(load, p)
	end
	Players.PlayerRemoving:Connect(release)

	task.spawn(function()
		while true do
			task.wait(cfg.AutosaveInterval)
			for player in entries do
				task.spawn(PlayerDataService.save, player, false)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in entries do
			pending += 1
			task.spawn(function()
				release(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
	local _ = registry
end

return PlayerDataService
