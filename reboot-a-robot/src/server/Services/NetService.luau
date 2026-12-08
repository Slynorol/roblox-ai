--!strict
--[[
	NetService
	The only entry point for client requests. One RemoteEvent ("Action")
	carries every action; handlers register with NetService.on. For each
	request it enforces, in order:
	  1. the action exists and its name is a short string
	  2. the per-player, per-action token bucket (GameConfig.RateLimits)
	  3. the player's profile is loaded (unless the action opts out)
	  4. the handler runs in pcall; errors are logged, never shown to players
	Handlers still validate every argument themselves (Utilities/Validate).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared.Config.GameConfig)

local NetService = {}

type Handler = (Player, any, ...any) -> ()
type Spec = { rate: number, burst: number, requireProfile: boolean }

local registry: any
local actions: { [string]: { spec: Spec, fn: Handler } } = {}
local buckets: { [Player]: { [string]: { tokens: number, last: number } } } = {}
local actionRemote: RemoteEvent
local messageRemote: RemoteEvent

function NetService.Init(r: any)
	registry = r
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	actionRemote = Instance.new("RemoteEvent")
	actionRemote.Name = "Action"
	actionRemote.Parent = folder
	messageRemote = Instance.new("RemoteEvent")
	messageRemote.Name = "Message"
	messageRemote.Parent = folder
	folder.Parent = ReplicatedStorage
end

function NetService.on(action: string, opts: { requireProfile: boolean? }?, fn: Handler)
	assert(not actions[action], "duplicate action " .. action)
	local limits = (GameConfig.RateLimits :: any)[action] or GameConfig.RateLimits.Default
	local o = opts or {}
	actions[action] = {
		spec = {
			rate = limits.rate,
			burst = limits.burst,
			requireProfile = if o.requireProfile == nil then true else o.requireProfile,
		},
		fn = fn,
	}
end

local function allow(player: Player, action: string, spec: Spec): boolean
	local per = buckets[player]
	if not per then
		per = {}
		buckets[player] = per
	end
	local now = os.clock()
	local b = per[action]
	if not b then
		b = { tokens = spec.burst, last = now }
		per[action] = b
	end
	b.tokens = math.min(spec.burst, b.tokens + (now - b.last) * spec.rate)
	b.last = now
	if b.tokens < 1 then
		return false
	end
	b.tokens -= 1
	return true
end

function NetService.send(player: Player, kind: string, payload: any)
	if player.Parent then
		messageRemote:FireClient(player, kind, payload)
	end
end

function NetService.broadcast(kind: string, payload: any)
	messageRemote:FireAllClients(kind, payload)
end

-- A short, friendly reason shown as a toast.
function NetService.deny(player: Player, reason: string)
	NetService.send(player, "Denied", reason)
end

function NetService.Start()
	actionRemote.OnServerEvent:Connect(function(player: Player, action: any, ...)
		if type(action) ~= "string" or #action > 32 then
			return
		end
		local entry = actions[action]
		if not entry then
			return
		end
		if not allow(player, action, entry.spec) then
			return
		end
		local profile = registry.PlayerDataService.get(player)
		if entry.spec.requireProfile and not profile then
			return
		end
		local ok, err = pcall(entry.fn, player, profile, ...)
		if not ok then
			warn(("[Net] %s from %s failed: %s"):format(action, player.Name, tostring(err)))
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)
end

return NetService
