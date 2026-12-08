--!strict
--[[
	Formulas
	Every balance calculation in the game. Reads Economy.json and nothing else.
	tools/simulate_economy.py mirrors these functions line for line, including
	Luau's floor(x + 0.5) rounding, so change both together.
]]

local Economy = require(script.Parent.Economy) :: any

local Formulas = {}

export type Cost = { credits: number, components: number, research: number }
export type Rates = { credits: number, components: number, research: number, lineModel: string? }

-- Upgrades whose effect is a flat amount (slots, hours) instead of a multiplier.
local ADDITIVE = { storage = true, assistant_slots = true, offline_capacity = true }

local upgradeById: { [string]: any } = {}
for _, u in Economy.upgrades do
	upgradeById[u.id] = u
end

local researchById: { [string]: any } = {}
for _, r in Economy.research do
	researchById[r.id] = r
end

local function round(x: number): number
	return math.floor(x + 0.5)
end

function Formulas.isFiniteNumber(n: any): boolean
	return type(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

-- Levels --------------------------------------------------------------------

function Formulas.xpToNext(level: number): number
	local lv = Economy.level
	return round(lv.xpBase * level ^ lv.xpExponent)
end

function Formulas.maxLevel(): number
	return Economy.level.maxLevel
end

-- Upgrades ------------------------------------------------------------------

function Formulas.upgradeDef(id: string): any
	return upgradeById[id]
end

function Formulas.researchDef(id: string): any
	return researchById[id]
end

-- Cost of buying the next level when the upgrade is currently at `level`.
function Formulas.upgradeCost(id: string, level: number): Cost
	local u = upgradeById[id]
	assert(u, "unknown upgrade " .. tostring(id))
	local credits = round(u.base * u.growth ^ level)
	local components = 0
	if u.componentBase > 0 and level >= u.componentFromLevel then
		components = math.ceil(u.componentBase * u.componentGrowth ^ (level - u.componentFromLevel))
	elseif u.componentBase == 0 and level >= u.componentFromLevel then
		-- tool upgrades start asking for a few Components once Components exist
		components = math.ceil(3 * u.componentGrowth ^ (level - u.componentFromLevel))
	end
	return { credits = credits, components = components, research = 0 }
end

-- Multiplicative upgrades return a multiplier (1 at level 0); additive ones
-- return the bonus amount (0 at level 0).
function Formulas.upgradeEffect(id: string, level: number): number
	local u = upgradeById[id]
	assert(u, "unknown upgrade " .. tostring(id))
	if ADDITIVE[id] then
		return u.effectPerLevel * level
	end
	return 1 + u.effectPerLevel * level
end

function Formulas.isAdditive(id: string): boolean
	return ADDITIVE[id] == true
end

-- Robots and restoration -------------------------------------------------------

function Formulas.robotStats(model: string): any
	return Economy.robots[model]
end

-- Quality is 1-3 stars from the share of Perfect repairs.
function Formulas.qualityFromRepairs(total: number, perfect: number): number
	if total <= 0 then
		return 1
	end
	local ratio = perfect / total
	if ratio >= 0.999 then
		return 3
	elseif ratio >= 0.5 then
		return 2
	end
	return 1
end

function Formulas.saleValue(model: string, quality: number, toolQualityLevel: number): number
	local r = Economy.robots[model]
	assert(r, "unknown robot " .. tostring(model))
	local q = Economy.restoration.qualityMultipliers[math.clamp(quality, 1, 3)]
	return math.floor(r.value * q * Formulas.upgradeEffect("tool_quality", toolQualityLevel))
end

function Formulas.xpForRestoration(value: number): number
	return math.floor(value * Economy.restoration.xpPerValue)
end

-- Rust hp removed per second of brush contact.
function Formulas.cleanRate(cleanPowerLevel: number): number
	return Economy.restoration.cleanRatePerSecond * Formulas.upgradeEffect("clean_power", cleanPowerLevel)
end

-- Bench helpers scrub on their own: hp per second.
function Formulas.assistCleanRate(benchPower: number): number
	return Economy.stations.bench.cleanPerPower * benchPower
end

function Formulas.repairDuration(model: string, repairSpeedLevel: number, benchPower: number): number
	local r = Economy.robots[model]
	local b = Economy.stations.bench
	local boost = 1 + math.min(b.repairBoostCap, b.repairBoostPerPower * benchPower)
	return r.repairSeconds / (Formulas.upgradeEffect("repair_speed", repairSpeedLevel) * boost)
end

function Formulas.deliveryDuration(conveyorLevel: number): number
	return Economy.restoration.deliverySeconds / Formulas.upgradeEffect("conveyor_speed", conveyorLevel)
end

function Formulas.rebootDuration(short: boolean): number
	local r = Economy.restoration
	return if short then r.rebootSecondsShort else r.rebootSeconds
end

-- Capacities ----------------------------------------------------------------------

function Formulas.storageCapacity(level: number, hasPass: boolean): number
	local inv = Economy.inventory
	return inv.baseStorage + Formulas.upgradeEffect("storage", level) + (if hasPass then inv.passStorageBonus else 0)
end

function Formulas.displayCapacity(hasPass: boolean): number
	local inv = Economy.inventory
	return inv.baseDisplay + (if hasPass then inv.passDisplayBonus else 0)
end

function Formulas.assistantCapacity(level: number, hasPass: boolean): number
	return Formulas.upgradeEffect("assistant_slots", level) + (if hasPass then Economy.inventory.passAssistantBonus else 0)
end

function Formulas.offlineCapSeconds(level: number, hasPass: boolean): number
	local hours = Economy.offline.baseCapHours
		+ Formulas.upgradeEffect("offline_capacity", level)
		+ (if hasPass then Economy.inventory.passOfflineBonusHours else 0)
	return hours * 3600
end

-- Automation ------------------------------------------------------------------------

-- Power a robot brings to a station; robots are best at their specialty.
function Formulas.workPower(model: string, station: string, specialty: string): number
	local r = Economy.robots[model]
	if not r then
		return 0
	end
	local m = if station == specialty then Economy.stations.matchMultiplier else 1
	return r.workPower * m
end

function Formulas.lineMaxTier(researchDone: { [string]: boolean }): number
	return Economy.stations.line.maxTier + (if researchDone.line_tier_2 then 2 else 0)
end

-- Per-second passive production from station power totals.
function Formulas.passiveRates(
	power: { [string]: number },
	researchDone: { [string]: boolean },
	automationLevel: number,
	researchRateLevel: number,
	lineValue: number
): Rates
	local st = Economy.stations
	local auto = Formulas.upgradeEffect("automation", automationLevel)
	local credits, components, research = 0, 0, 0
	if researchDone.restoration_line then
		credits = (power.line or 0) / st.line.secondsPerRobotPerPower * lineValue * st.line.valueShare * auto
	end
	if researchDone.parts_sorter then
		components = (power.sorter or 0) * st.sorter.componentsPerMinutePerPower / 60 * auto
	end
	if researchDone.research_desk then
		research = (power.research or 0)
			* st.research.researchPerMinutePerPower
			/ 60
			* auto
			* Formulas.upgradeEffect("research_rate", researchRateLevel)
	end
	return { credits = credits, components = components, research = research }
end

-- Offline earnings: elapsed is validated server time; never negative, capped.
function Formulas.offlineEarnings(rates: Rates, elapsed: number, capSeconds: number): Cost
	local t = math.clamp(elapsed, 0, capSeconds)
	local eff = Economy.offline.efficiency
	return {
		credits = math.floor(rates.credits * t * eff),
		components = math.floor(rates.components * t * eff),
		research = math.floor(rates.research * t * eff),
	}
end

return Formulas
