--!strict
--[[
	SalvageService
	Chooses and delivers salvage to the bench.

	  RequestSalvage(model)  pick the salvage you want next; delivered at once
	                         when the bench is free, otherwise after this robot
	Salvage costs Credits (and later Components). The Tin Bot is always free,
	so a player can never get stuck with an empty bench and no money.

	Discovery bonus: every Economy.discovery.bonusEvery deliveries, if there is
	an unlocked model the player has never restored, that model is delivered
	free instead. Deterministic: same play, same result.
]]

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy) :: any
local Formulas = require(Shared.Config.Formulas)
local Progression = require(Shared.Systems.Progression)
local Restoration = require(Shared.Systems.Restoration)
local Robots = require(Shared.RobotDefinitions.Robots) :: any
local Validate = require(Shared.Utilities.Validate)

local SalvageService = {}

local registry: any

function SalvageService.Init(r: any)
	registry = r
end

local function repairKinds(model: string): { string }
	local def = Robots.ById[model]
	local kinds = {}
	for _, rep in def.repairs do
		table.insert(kinds, rep.kind)
	end
	return kinds
end

local function bonusModel(p: any): string?
	for _, id in Progression.availableModels(p) do
		if not p.discovered[id] then
			return id
		end
	end
	return nil
end

-- Puts a new job on the bench. Returns false when the bench is busy or the
-- player cannot pay; nothing is spent in that case.
function SalvageService.deliver(player: Player, model: string): boolean
	local p = registry.PlayerDataService.get(player)
	if not p or p.bench then
		return false
	end
	if not Progression.modelAvailable(p, model) then
		model = "tin_bot"
	end
	local bonus = false
	local nextCount = p.discoveryCounter + 1
	if nextCount % Economy.discovery.bonusEvery == 0 then
		local b = bonusModel(p)
		if b then
			model = b
			bonus = true
		end
	end
	if not bonus then
		local cost = Progression.salvageCost(model)
		if not Progression.canAfford(p, cost) then
			model = "tin_bot"
			cost = Progression.salvageCost(model)
		end
		if not registry.EconomyService.spend(player, cost, "salvage_" .. model) then
			return false
		end
	end
	p.discoveryCounter = nextCount
	local def = Robots.ById[model]
	local now = workspace:GetServerTimeNow()
	local uid = string.sub(HttpService:GenerateGUID(false), 1, 8)
	local conveyor = p.upgrades.conveyor_speed or 0
	p.bench = Restoration.newJob(uid, model, def.patchCount, repairKinds(model), now, Formulas.deliveryDuration(conveyor), bonus)
	registry.RestorationService.publish(player)
	if bonus then
		registry.NetService.send(player, "Toast", { text = "Rare find! An undiscovered robot arrived for free.", kind = "bonus" })
	end
	return true
end

-- Called when the bench is cleared: delivers the player's chosen salvage.
function SalvageService.autoNext(player: Player)
	local p = registry.PlayerDataService.get(player)
	if p and not p.bench then
		SalvageService.deliver(player, p.lastSalvage)
	end
end

function SalvageService.Start()
	registry.NetService.on("RequestSalvage", nil, function(player: Player, p: any, model: any)
		if not Validate.id(model) or not Formulas.robotStats(model) then
			return
		end
		local ok = Progression.modelAvailable(p, model)
		if not ok then
			registry.NetService.deny(player, "That salvage is not available yet.")
			return
		end
		p.lastSalvage = model
		registry.EconomyService.sync(player)
		if not p.bench then
			if not Progression.canAfford(p, Progression.salvageCost(model)) then
				registry.NetService.deny(player, "Not enough resources for that salvage.")
				return
			end
			SalvageService.deliver(player, model)
		else
			registry.NetService.send(player, "Toast", { text = "Queued: arrives after this robot.", kind = "info" })
		end
	end)
end

return SalvageService
