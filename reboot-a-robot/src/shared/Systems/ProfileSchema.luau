--!strict
--[[
	ProfileSchema
	Creates, migrates and sanitises saved profiles. Pure functions, no Roblox
	services, so every path is unit tested.

	Versions
	  1  early prototype: robots stored as an array `inventory`, no contracts
	  2  robots keyed by uid, contracts, flags, receipts, production timestamp
]]

local Formulas = require(script.Parent.Parent.Config.Formulas)

local ProfileSchema = {}

ProfileSchema.Version = 2

local DEFAULT_SETTINGS = {
	musicVolume = 0.5,
	effectsVolume = 0.8,
	ambienceVolume = 0.6,
	reducedMotion = false,
	reducedEffects = false,
	shortReboots = false,
	showHints = true,
	graphics = "Auto",
}

function ProfileSchema.defaultSettings(): { [string]: any }
	return table.clone(DEFAULT_SETTINGS)
end

function ProfileSchema.new(now: number): any
	return {
		schema = ProfileSchema.Version,
		credits = 0,
		components = 0,
		research = 0,
		level = 1,
		xp = 0,
		upgrades = {},
		researchDone = {},
		discovered = {},
		mastery = {},
		streaks = {},
		robots = {},
		nextSerial = 1,
		bench = nil,
		lastSalvage = "tin_bot",
		totals = { restored = 0, sold = 0, employed = 0, upgrades = 0, componentsEarned = 0, creditsEarned = 0 },
		contracts = { progress = {}, claimed = {} },
		tutorial = { step = "clean", done = false },
		settings = ProfileSchema.defaultSettings(),
		flags = {},
		firsts = {},
		discoveryCounter = 0,
		lastProductionTime = now,
		receipts = {},
		createdAt = now,
	}
end

-- Each step takes data at version N and returns it at version N + 1.
local MIGRATIONS: { [number]: (any, number) -> any } = {
	[1] = function(data, now)
		local robots = {}
		if type(data.inventory) == "table" then
			for _, r in data.inventory do
				if type(r) == "table" and type(r.uid) == "string" then
					robots[r.uid] = r
				end
			end
		end
		data.inventory = nil
		data.robots = robots
		data.contracts = { progress = {}, claimed = {} }
		data.flags = data.flags or {}
		data.firsts = data.firsts or {}
		data.receipts = data.receipts or {}
		data.lastProductionTime = data.lastProductionTime or now
		data.schema = 2
		return data
	end,
}

-- Returns the migrated data, or nil and a reason. A save written by a newer
-- server version is refused so an old server can never downgrade it.
function ProfileSchema.migrate(data: any, now: number): (any?, string?)
	if type(data) ~= "table" then
		return nil, "not_a_table"
	end
	if type(data.schema) ~= "number" then
		return nil, "missing_schema"
	end
	if data.schema > ProfileSchema.Version then
		return nil, "newer_schema"
	end
	while data.schema < ProfileSchema.Version do
		local step = MIGRATIONS[data.schema]
		if not step then
			return nil, "no_migration_from_" .. tostring(data.schema)
		end
		data = step(data, now)
	end
	return data, nil
end

local function num(v: any, default: number, min: number?, max: number?): number
	if not Formulas.isFiniteNumber(v) then
		return default
	end
	if min and v < min then
		return min
	end
	if max and v > max then
		return max
	end
	return v
end

local function tbl(v: any): any
	return if type(v) == "table" then v else {}
end

local ROLES = { stored = true, display = true, staff = true }
local STATIONS = { bench = true, sorter = true, research = true, line = true }

-- Repairs every field in place so the rest of the game can trust the shape.
-- Unknown upgrade ids and broken robot records are dropped; nothing valid is lost.
function ProfileSchema.sanitize(p: any, now: number): any
	local base = ProfileSchema.new(now)
	p.credits = math.floor(num(p.credits, 0, 0))
	p.components = math.floor(num(p.components, 0, 0))
	p.research = math.floor(num(p.research, 0, 0))
	p.level = math.floor(num(p.level, 1, 1, Formulas.maxLevel()))
	p.xp = math.floor(num(p.xp, 0, 0))
	p.upgrades = tbl(p.upgrades)
	for id, lvl in p.upgrades do
		local def = Formulas.upgradeDef(id)
		p.upgrades[id] = if def then math.floor(num(lvl, 0, 0, def.maxLevel)) else nil
	end
	for _, key in { "researchDone", "discovered", "flags", "firsts" } do
		local t = tbl(p[key])
		for k, v in t do
			if type(k) ~= "string" or v ~= true then
				t[k] = nil
			end
		end
		p[key] = t
	end
	for _, key in { "mastery", "streaks" } do
		local t = tbl(p[key])
		for k, v in t do
			t[k] = if Formulas.robotStats(k) then math.floor(num(v, 0, 0)) else nil
		end
		p[key] = t
	end
	p.robots = tbl(p.robots)
	for uid, r in p.robots do
		local ok = type(uid) == "string"
			and type(r) == "table"
			and r.uid == uid
			and Formulas.robotStats(r.model) ~= nil
			and ROLES[r.role] == true
		if not ok then
			p.robots[uid] = nil
			continue
		end
		r.variant = if type(r.variant) == "string" then r.variant else "standard"
		r.quality = math.floor(num(r.quality, 1, 1, 3))
		r.value = math.floor(num(r.value, 0, 0))
		if r.role == "staff" and not STATIONS[r.station] then
			r.role = "stored"
		end
		if r.role ~= "staff" then
			r.station = nil
		end
	end
	p.nextSerial = math.floor(num(p.nextSerial, 1, 1))
	for uid in p.robots do
		local n = tonumber(string.sub(uid, 2))
		if n and n >= p.nextSerial then
			p.nextSerial = n + 1 -- never reissue a uid
		end
	end
	if type(p.bench) ~= "table" or type(p.bench.uid) ~= "string" or not Formulas.robotStats(p.bench.model) then
		p.bench = nil
	end
	p.lastSalvage = if type(p.lastSalvage) == "string" and Formulas.robotStats(p.lastSalvage) then p.lastSalvage else "tin_bot"
	p.totals = tbl(p.totals)
	for k, v in base.totals do
		p.totals[k] = math.floor(num(p.totals[k], v, 0))
	end
	p.contracts = tbl(p.contracts)
	p.contracts.progress = tbl(p.contracts.progress)
	p.contracts.claimed = tbl(p.contracts.claimed)
	p.tutorial = tbl(p.tutorial)
	p.tutorial.step = if type(p.tutorial.step) == "string" then p.tutorial.step else "clean"
	p.tutorial.done = p.tutorial.done == true
	p.settings = tbl(p.settings)
	for k, v in DEFAULT_SETTINGS do
		if type(p.settings[k]) ~= type(v) then
			p.settings[k] = v
		end
	end
	p.discoveryCounter = math.floor(num(p.discoveryCounter, 0, 0))
	-- a timestamp in the future would pay offline earnings early; clamp it
	p.lastProductionTime = num(p.lastProductionTime, now, 0, now)
	p.receipts = tbl(p.receipts)
	p.createdAt = num(p.createdAt, now, 0)
	p.schema = ProfileSchema.Version
	return p
end

return ProfileSchema
