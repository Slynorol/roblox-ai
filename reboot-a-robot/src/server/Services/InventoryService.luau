--!strict
--[[
	InventoryService
	Moves restored robots between storage, the display shelf and stations,
	and sells stored robots. Publishes the shelf and staff on the plot so
	every client (including visitors) draws them.

	  SetRole(uid, role, station?)  role = stored | display | staff
	  SellRobot(uid)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Inventory = require(Shared.Systems.Inventory)
local Validate = require(Shared.Utilities.Validate)

local InventoryService = {}

local registry: any

local ROLES = { stored = true, display = true, staff = true }
local STATIONS = { bench = true, sorter = true, research = true, line = true }

function InventoryService.Init(r: any)
	registry = r
end

local function brief(r: any): any
	return { u = r.uid, m = r.model, v = r.variant, q = r.quality }
end

function InventoryService.publish(player: Player)
	local p = registry.PlayerDataService.get(player)
	if not p then
		return
	end
	local display = {}
	for _, r in Inventory.displayed(p) do
		table.insert(display, brief(r))
	end
	local staff = {}
	for _, station in Inventory.Stations do
		local list = {}
		for _, r in Inventory.staffAt(p, station) do
			table.insert(list, brief(r))
		end
		staff[station] = list
	end
	registry.PlotService.publish(player, "Robots", { display = display, staff = staff })
end

local function uidOk(p: any, uid: any): any?
	if type(uid) ~= "string" or #uid > 16 then
		return nil
	end
	return p.robots[uid]
end

function InventoryService.Start()
	local Net = registry.NetService

	registry.PlotService.Assigned:Connect(function(player: Player)
		InventoryService.publish(player)
	end)

	Net.on("SetRole", nil, function(player: Player, p: any, uid: any, role: any, station: any)
		local rec = uidOk(p, uid)
		if not rec or not Validate.oneOf(role, ROLES) then
			return
		end
		if role == "staff" and not Validate.oneOf(station, STATIONS) then
			return
		end
		if rec.role == role and rec.station == station then
			return
		end
		local owned = registry.EconomyService.passes(player)
		-- free the robot's current place before checking room in the new one
		local oldRole, oldStation = rec.role, rec.station
		rec.role, rec.station = "__moving", nil
		local ok, why = true, nil
		if role == "staff" then
			ok, why = Inventory.canStaff(p, station, owned)
		elseif not Inventory.hasRoom(p, role, owned) then
			ok, why = false, role .. "_full"
		end
		if not ok then
			rec.role, rec.station = oldRole, oldStation
			Net.deny(player, if why == "no_assistant_slots"
				then "No free assistant slots. Upgrade Assistant Slots first."
				elseif why == "station_full" then "That station is full."
				elseif why == "station_locked" then "Research that station first."
				elseif why == "display_full" then "Your display shelf is full."
				else "Your storage is full.")
			return
		end
		rec.role = role
		rec.station = if role == "staff" then station else nil
		if role == "staff" then
			p.totals.employed += 1
			registry.EconomyService.contractEvent(player, p, "employ")
			registry.AnalyticsService.milestone(player, p, "first_assistant")
		end
		InventoryService.publish(player)
		registry.EconomyService.sync(player)
		registry.EconomyService.publishWorkshop(player)
	end)

	Net.on("SellRobot", nil, function(player: Player, p: any, uid: any)
		local rec = uidOk(p, uid)
		if not rec then
			return
		end
		p.robots[rec.uid] = nil
		p.totals.sold += 1
		registry.EconomyService.grant(player, { credits = rec.value }, "sell_" .. rec.model)
		registry.EconomyService.contractEvent(player, p, "sell")
		Net.send(player, "Sold", { uid = rec.uid, value = rec.value })
		InventoryService.publish(player)
		registry.EconomyService.sync(player)
	end)
end

return InventoryService
