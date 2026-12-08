--!strict
--[[
	Inventory
	Robot records and where they live: storage, the display shelf, or a
	station as staff. Capacities come from Formulas; passes are passed in as
	a set of owned pass ids so this module stays pure.
]]

local Formulas = require(script.Parent.Parent.Config.Formulas)
local Robots = require(script.Parent.Parent.RobotDefinitions.Robots) :: any

local Inventory = {}

export type Passes = { [string]: boolean }

Inventory.Stations = { "bench", "sorter", "research", "line" }

-- Which research opens each station (the bench is always open).
Inventory.StationResearch = {
	bench = nil :: string?,
	sorter = "parts_sorter",
	research = "research_desk",
	line = "restoration_line",
}

-- Spots per station (matches PlotLayout.Stations).
Inventory.StationSpots = 4

function Inventory.count(p: any, role: string, station: string?): number
	local n = 0
	for _, r in p.robots do
		if r.role == role and (station == nil or r.station == station) then
			n += 1
		end
	end
	return n
end

function Inventory.capacity(p: any, role: string, passes: Passes): number
	if role == "stored" then
		return Formulas.storageCapacity(p.upgrades.storage or 0, passes.StorageExpansion == true)
	elseif role == "display" then
		return Formulas.displayCapacity(passes.DisplayExpansion == true)
	elseif role == "staff" then
		return Formulas.assistantCapacity(p.upgrades.assistant_slots or 0, passes.ExtraAssistants == true)
	end
	return 0
end

function Inventory.hasRoom(p: any, role: string, passes: Passes): boolean
	return Inventory.count(p, role) < Inventory.capacity(p, role, passes)
end

function Inventory.stationOpen(p: any, station: string): boolean
	if station == "bench" then
		return true
	end
	local req = (Inventory.StationResearch :: any)[station]
	return req ~= nil and p.researchDone[req] == true
end

-- Staff can only be placed at an open station with a free spot.
function Inventory.canStaff(p: any, station: string, passes: Passes): (boolean, string?)
	if not Inventory.stationOpen(p, station) then
		return false, "station_locked"
	end
	if Inventory.count(p, "staff", station) >= Inventory.StationSpots then
		return false, "station_full"
	end
	if not Inventory.hasRoom(p, "staff", passes) then
		return false, "no_assistant_slots"
	end
	return true, nil
end

function Inventory.create(p: any, model: string, variant: string, quality: number, value: number): any
	local uid = "R" .. tostring(p.nextSerial)
	p.nextSerial += 1
	local rec = { uid = uid, model = model, variant = variant, quality = quality, value = value, role = "stored" }
	p.robots[uid] = rec
	return rec
end

-- Total work power at each station from employed robots.
function Inventory.stationPower(p: any): { [string]: number }
	local power = { bench = 0, sorter = 0, research = 0, line = 0 }
	for _, r in p.robots do
		if r.role == "staff" and r.station and power[r.station] ~= nil then
			local def = Robots.ById[r.model]
			local specialty = if def then def.station else ""
			power[r.station] += Formulas.workPower(r.model, r.station, specialty) * (1 + (r.quality - 1) * 0.1)
		end
	end
	return power
end

-- Staff at a station, sorted by uid so spot assignment is stable.
function Inventory.staffAt(p: any, station: string): { any }
	local list = {}
	for _, r in p.robots do
		if r.role == "staff" and r.station == station then
			table.insert(list, r)
		end
	end
	table.sort(list, function(a, b)
		return (tonumber(string.sub(a.uid, 2)) or 0) < (tonumber(string.sub(b.uid, 2)) or 0)
	end)
	return list
end

function Inventory.displayed(p: any): { any }
	local list = {}
	for _, r in p.robots do
		if r.role == "display" then
			table.insert(list, r)
		end
	end
	table.sort(list, function(a, b)
		return (tonumber(string.sub(a.uid, 2)) or 0) < (tonumber(string.sub(b.uid, 2)) or 0)
	end)
	return list
end

return Inventory
