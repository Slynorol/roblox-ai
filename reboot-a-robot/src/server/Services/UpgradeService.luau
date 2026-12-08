--!strict
--[[
	UpgradeService
	BuyUpgrade(id): one level of a tool or workshop upgrade. Costs, caps and
	level requirements all come from Economy.json through Formulas.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Config.Formulas)
local Validate = require(Shared.Utilities.Validate)

local UpgradeService = {}

local registry: any

function UpgradeService.Init(r: any)
	registry = r
end

function UpgradeService.Start()
	local Net = registry.NetService
	Net.on("BuyUpgrade", nil, function(player: Player, p: any, id: any)
		if not Validate.id(id) then
			return
		end
		local def = Formulas.upgradeDef(id)
		if not def then
			return
		end
		local level = p.upgrades[id] or 0
		if level >= def.maxLevel then
			Net.deny(player, "That upgrade is already maxed.")
			return
		end
		if p.level < def.requiresLevel then
			Net.deny(player, ("Reach level %d to unlock this upgrade."):format(def.requiresLevel))
			return
		end
		local cost = Formulas.upgradeCost(id, level)
		if not registry.EconomyService.spend(player, cost, "upgrade_" .. id) then
			return
		end
		p.upgrades[id] = level + 1
		p.totals.upgrades += 1
		registry.AnalyticsService.milestone(player, p, "first_upgrade")
		registry.EconomyService.contractEvent(player, p, "upgrade")
		registry.SettingsService.advanceTutorial(player, "salvage")
		Net.send(player, "Upgraded", { id = id, level = level + 1 })
		registry.EconomyService.sync(player)
		registry.EconomyService.publishWorkshop(player)
	end)
end

return UpgradeService
