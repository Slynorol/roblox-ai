--!strict
--[[
	EconomyService
	Owns every change to currencies and experience, and keeps clients in sync.

	  grant / spend / addXp   the only way other services touch the wallet
	  sync(player)            full profile snapshot (coalesced, 0.15 s)
	  syncWallet(player)      small currency-only update (coalesced, 0.25 s)
	  publishWorkshop(player) replicated workshop summary for every client
	  contractEvent(...)      feeds the contract board

	Every change is logged to AnalyticsService.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Config.Formulas)
local Progression = require(Shared.Systems.Progression)
local Inventory = require(Shared.Systems.Inventory)
local Contracts = require(Shared.Systems.Contracts)

local EconomyService = {}

local registry: any
local fullPending: { [Player]: boolean } = {}
local walletPending: { [Player]: boolean } = {}

function EconomyService.Init(r: any)
	registry = r
end

local function passes(player: Player): { [string]: boolean }
	return registry.MonetizationService.owned(player)
end
EconomyService.passes = passes

-- Everything the owning client needs to draw its HUD and panels.
function EconomyService.snapshot(player: Player, p: any): any
	local owned = passes(player)
	return {
		credits = p.credits,
		components = p.components,
		research = p.research,
		level = p.level,
		xp = p.xp,
		xpToNext = Formulas.xpToNext(p.level),
		era = Progression.era(p),
		upgrades = p.upgrades,
		researchDone = p.researchDone,
		discovered = p.discovered,
		mastery = p.mastery,
		robots = p.robots,
		lastSalvage = p.lastSalvage,
		totals = p.totals,
		contracts = p.contracts,
		tutorial = p.tutorial,
		settings = p.settings,
		flags = p.flags,
		passes = owned,
		capacity = {
			stored = Inventory.capacity(p, "stored", owned),
			display = Inventory.capacity(p, "display", owned),
			staff = Inventory.capacity(p, "staff", owned),
		},
		rates = registry.AutomationService.rates(player),
		discoveryCounter = p.discoveryCounter,
	}
end

function EconomyService.sync(player: Player)
	if fullPending[player] then
		return
	end
	fullPending[player] = true
	task.delay(0.15, function()
		fullPending[player] = nil
		walletPending[player] = nil
		local p = registry.PlayerDataService.get(player)
		if p then
			registry.NetService.send(player, "Profile", EconomyService.snapshot(player, p))
		end
	end)
end

function EconomyService.syncWallet(player: Player)
	if walletPending[player] or fullPending[player] then
		return
	end
	walletPending[player] = true
	task.delay(0.25, function()
		walletPending[player] = nil
		local p = registry.PlayerDataService.get(player)
		if p then
			registry.NetService.send(player, "Wallet", {
				credits = p.credits,
				components = p.components,
				research = p.research,
				level = p.level,
				xp = p.xp,
				xpToNext = Formulas.xpToNext(p.level),
			})
		end
	end)
end

-- Replicated to every client through the plot attribute.
function EconomyService.publishWorkshop(player: Player)
	local p = registry.PlayerDataService.get(player)
	if not p then
		return
	end
	registry.PlotService.publish(player, "Workshop", {
		level = p.level,
		era = Progression.era(p),
		research = p.researchDone,
		upgrades = p.upgrades,
		line = registry.AutomationService.lineModel(player),
		restored = p.totals.restored,
	})
end

function EconomyService.contractEvent(player: Player, p: any, event: string, data: any?)
	local done = Contracts.record(p, event, data)
	for _, id in done do
		local c = Contracts.def(id)
		registry.NetService.send(player, "ContractComplete", { id = id, title = c and c.title or id })
	end
end

function EconomyService.grant(player: Player, amount: Progression.Amount, reason: string)
	local p = registry.PlayerDataService.get(player)
	if not p then
		return
	end
	Progression.grant(p, amount)
	local A = registry.AnalyticsService
	if (amount.credits or 0) > 0 then
		A.economy(player, "source", "Credits", amount.credits or 0, p.credits, reason)
		EconomyService.contractEvent(player, p, "earn", { amount = amount.credits })
	end
	if (amount.components or 0) > 0 then
		A.economy(player, "source", "Components", amount.components or 0, p.components, reason)
	end
	if (amount.research or 0) > 0 then
		A.economy(player, "source", "Research", amount.research or 0, p.research, reason)
	end
	EconomyService.syncWallet(player)
end

-- Returns false (and denies with a toast) when the player cannot afford it.
function EconomyService.spend(player: Player, cost: Progression.Amount, reason: string): boolean
	local p = registry.PlayerDataService.get(player)
	if not p or not Progression.spend(p, cost) then
		registry.NetService.deny(player, "Not enough resources yet.")
		return false
	end
	local A = registry.AnalyticsService
	if (cost.credits or 0) > 0 then
		A.economy(player, "sink", "Credits", cost.credits or 0, p.credits, reason)
	end
	if (cost.components or 0) > 0 then
		A.economy(player, "sink", "Components", cost.components or 0, p.components, reason)
	end
	if (cost.research or 0) > 0 then
		A.economy(player, "sink", "Research", cost.research or 0, p.research, reason)
	end
	EconomyService.syncWallet(player)
	return true
end

function EconomyService.addXp(player: Player, xp: number)
	local p = registry.PlayerDataService.get(player)
	if not p then
		return
	end
	local before = p.level
	local gained = Progression.addXp(p, xp)
	if gained > 0 then
		-- new salvage this level opens up
		local unlocked = {}
		for _, id in Progression.allModels() do
			local r = Formulas.robotStats(id)
			if r.unlockLevel > before and r.unlockLevel <= p.level and Progression.eraOpen(p, r.era) then
				table.insert(unlocked, id)
			end
		end
		registry.NetService.send(player, "LevelUp", { level = p.level, unlocked = unlocked })
		registry.AnalyticsService.progression(player, "level", "complete", p.level)
		EconomyService.sync(player)
		EconomyService.publishWorkshop(player)
	else
		EconomyService.syncWallet(player)
	end
end

function EconomyService.Start()
	registry.PlayerDataService.Loaded:Connect(function(player: Player, _p: any)
		EconomyService.sync(player)
	end)
	registry.PlotService.Assigned:Connect(function(player: Player)
		EconomyService.publishWorkshop(player)
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		fullPending[player] = nil
		walletPending[player] = nil
	end)
end

return EconomyService
