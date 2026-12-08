--!strict
--[[
	AutomationService
	Passive production from employed robots, online and offline.

	Online: one loop every GameConfig.Automation.TickInterval seconds adds
	each player's per-second rates; fractions carry over between ticks.

	Offline: unlocked by the first automated station (a robot employed at the
	sorter, research desk or line once it is built). On join, production for
	the time away is paid using server timestamps (os.time) only, capped by
	Formulas.offlineCapSeconds. A clock that moved backwards pays nothing.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Formulas = require(Shared.Config.Formulas)
local GameConfig = require(Shared.Config.GameConfig)
local Inventory = require(Shared.Systems.Inventory)
local Progression = require(Shared.Systems.Progression)

local AutomationService = {}

local registry: any
local carry: { [Player]: { credits: number, components: number, research: number } } = {}
local AUTOMATED_SORTER_BONUS = 1.25

function AutomationService.Init(r: any)
	registry = r
end

-- The best robot the line can rebuild: highest tier discovered within the
-- line's tier limit. Returns nil when the line is not built.
local function lineModelFor(p: any): string?
	if not p.researchDone.restoration_line then
		return nil
	end
	local maxTier = Formulas.lineMaxTier(p.researchDone)
	local best, bestTier = nil, 0
	for _, id in Progression.allModels() do
		local r = Formulas.robotStats(id)
		if p.discovered[id] and r.tier <= maxTier and r.tier > bestTier then
			best, bestTier = id, r.tier
		end
	end
	return best
end

function AutomationService.lineModel(player: Player): string?
	local p = registry.PlayerDataService.get(player)
	return if p then lineModelFor(p) else nil
end

function AutomationService.ratesFor(p: any): Formulas.Rates
	local power = Inventory.stationPower(p)
	local model = lineModelFor(p)
	local lineValue = if model then Formulas.robotStats(model).value else 0
	local rates = Formulas.passiveRates(power, p.researchDone, p.upgrades.automation or 0, p.upgrades.research_rate or 0, lineValue)
	if p.researchDone.automated_sorter then
		rates.credits *= AUTOMATED_SORTER_BONUS
	end
	rates.lineModel = model
	return rates
end

function AutomationService.rates(player: Player): any
	local p = registry.PlayerDataService.get(player)
	if not p then
		return { credits = 0, components = 0, research = 0 }
	end
	return AutomationService.ratesFor(p)
end

local function isAutomated(rates: Formulas.Rates): boolean
	return rates.credits > 0 or rates.components > 0 or rates.research > 0
end

local function payOffline(player: Player, p: any)
	if not p.flags.automated then
		p.lastProductionTime = os.time()
		return
	end
	local elapsed = os.time() - p.lastProductionTime
	p.lastProductionTime = os.time()
	if elapsed < 60 then
		return
	end
	local owned = registry.EconomyService.passes(player)
	local cap = Formulas.offlineCapSeconds(p.upgrades.offline_capacity or 0, owned.OfflineBoost == true)
	local rates = AutomationService.ratesFor(p)
	local earned = Formulas.offlineEarnings(rates, elapsed, cap)
	if earned.credits + earned.components + earned.research <= 0 then
		return
	end
	registry.EconomyService.grant(player, earned, "offline")
	registry.NetService.send(player, "Offline", {
		seconds = math.min(elapsed, cap),
		away = elapsed,
		cap = cap,
		credits = earned.credits,
		components = earned.components,
		research = earned.research,
	})
end

local function tick(dt: number)
	for player, p in registry.PlayerDataService.all() do
		local rates = AutomationService.ratesFor(p)
		if isAutomated(rates) and not p.flags.automated then
			p.flags.automated = true
			registry.AnalyticsService.milestone(player, p, "first_automation")
			registry.NetService.send(player, "Toast", { text = "Automation online! Your workshop now earns while you are away.", kind = "bonus" })
			registry.EconomyService.sync(player)
		end
		p.lastProductionTime = os.time()
		if not isAutomated(rates) then
			continue
		end
		local c = carry[player]
		if not c then
			c = { credits = 0, components = 0, research = 0 }
			carry[player] = c
		end
		c.credits += rates.credits * dt
		c.components += rates.components * dt
		c.research += rates.research * dt
		local whole = { credits = math.floor(c.credits), components = math.floor(c.components), research = math.floor(c.research) }
		if whole.credits + whole.components + whole.research > 0 then
			c.credits -= whole.credits
			c.components -= whole.components
			c.research -= whole.research
			registry.EconomyService.grant(player, whole, "automation")
		end
	end
end

function AutomationService.Start()
	registry.PlayerDataService.Loaded:Connect(function(player: Player, p: any)
		payOffline(player, p)
	end)
	Players.PlayerRemoving:Connect(function(player)
		carry[player] = nil
	end)
	local interval = GameConfig.Automation.TickInterval
	task.spawn(function()
		while true do
			task.wait(interval)
			local ok, err = pcall(tick, interval)
			if not ok then
				warn("[Automation] tick failed: " .. tostring(err))
			end
		end
	end)
end

-- Studio dev tools: pretend the player was away for `seconds`.
function AutomationService.devOffline(player: Player, seconds: number)
	local p = registry.PlayerDataService.get(player)
	if p then
		p.flags.automated = true
		p.lastProductionTime = os.time() - seconds
		payOffline(player, p)
	end
end

return AutomationService
