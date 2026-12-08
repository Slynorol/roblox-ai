--!strict
--[[
	DevService
	Testing shortcuts for the Studio dev panel. Registered ONLY when
	GameConfig.devToolsEnabled() is true, which requires RunService:IsStudio().
	In a live server the "Dev" action does not exist, so a client cannot call it.

	Dev(command, value?)
	  credits n | components n | research n | level n | finish | deliver model
	  offline seconds | unlock_all | reset
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy) :: any
local Formulas = require(Shared.Config.Formulas)
local GameConfig = require(Shared.Config.GameConfig)
local Validate = require(Shared.Utilities.Validate)

local DevService = {}

local registry: any

function DevService.Init(r: any)
	registry = r
end

function DevService.Start()
	if not GameConfig.devToolsEnabled() then
		return
	end
	local Net = registry.NetService
	local E = registry.EconomyService
	workspace:SetAttribute("DevTools", true)

	Net.on("Dev", nil, function(player: Player, p: any, command: any, value: any)
		if not Validate.id(command) then
			return
		end
		if command == "credits" and Validate.int(value, 0, 1e9) then
			E.grant(player, { credits = value }, "dev")
		elseif command == "components" and Validate.int(value, 0, 1e9) then
			E.grant(player, { components = value }, "dev")
		elseif command == "research" and Validate.int(value, 0, 1e9) then
			E.grant(player, { research = value }, "dev")
		elseif command == "level" and Validate.int(value, 1, Formulas.maxLevel()) then
			p.level = value
			p.xp = 0
			E.sync(player)
			E.publishWorkshop(player)
		elseif command == "finish" then
			registry.RestorationService.devFinish(player)
		elseif command == "deliver" and Validate.id(value) and Formulas.robotStats(value) then
			p.bench = nil
			registry.RestorationService.publish(player)
			p.lastSalvage = value
			p.credits += Formulas.robotStats(value).salvageCost
			p.components += Formulas.robotStats(value).salvageComponents
			registry.SalvageService.deliver(player, value)
		elseif command == "offline" and Validate.int(value, 0, 86400) then
			registry.AutomationService.devOffline(player, value)
		elseif command == "unlock_all" then
			for _, r in Economy.research do
				p.researchDone[r.id] = true
			end
			for id in Economy.robots do
				p.discovered[id] = true
			end
			p.level = math.max(p.level, 20)
			E.sync(player)
			E.publishWorkshop(player)
		elseif command == "reset" then
			registry.PlayerDataService.resetForDev(player)
			registry.RestorationService.publish(player)
			registry.InventoryService.publish(player)
			E.publishWorkshop(player)
			task.delay(GameConfig.Interaction.FirstDeliveryDelay, registry.SalvageService.autoNext, player)
		end
	end)
	print("[Dev] Studio dev tools enabled (never available in live servers).")
end

return DevService
