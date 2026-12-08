--!strict
--[[
	Progression
	Wallet, experience, levels, era and feature unlocks. Pure functions over
	a profile table; the server services are the only callers that mutate.
]]

local Economy = require(script.Parent.Parent.Config.Economy) :: any
local Formulas = require(script.Parent.Parent.Config.Formulas)
local Eras = require(script.Parent.Parent.Config.Eras)

local Progression = {}

export type Amount = { credits: number?, components: number?, research: number? }

function Progression.canAfford(p: any, cost: Amount): boolean
	return p.credits >= (cost.credits or 0) and p.components >= (cost.components or 0) and p.research >= (cost.research or 0)
end

-- Returns false and changes nothing when the player cannot afford it.
function Progression.spend(p: any, cost: Amount): boolean
	if not Progression.canAfford(p, cost) then
		return false
	end
	p.credits -= cost.credits or 0
	p.components -= cost.components or 0
	p.research -= cost.research or 0
	return true
end

function Progression.grant(p: any, amount: Amount)
	local c = math.max(0, math.floor(amount.credits or 0))
	local k = math.max(0, math.floor(amount.components or 0))
	local r = math.max(0, math.floor(amount.research or 0))
	p.credits += c
	p.components += k
	p.research += r
	p.totals.creditsEarned += c
	p.totals.componentsEarned += k
end

-- Adds experience and returns how many levels were gained.
function Progression.addXp(p: any, xp: number): number
	if xp <= 0 then
		return 0
	end
	p.xp += math.floor(xp)
	local gained = 0
	while p.level < Formulas.maxLevel() do
		local need = Formulas.xpToNext(p.level)
		if p.xp < need then
			break
		end
		p.xp -= need
		p.level += 1
		gained += 1
	end
	if p.level >= Formulas.maxLevel() then
		p.xp = 0
	end
	return gained
end

-- Highest era whose licence research is done (era 1 is always open).
function Progression.era(p: any): number
	local era = 1
	for _, e in Eras do
		if e.implemented and (e.unlockResearch == nil or p.researchDone[e.unlockResearch]) then
			era = math.max(era, e.id)
		end
	end
	return era
end

function Progression.eraOpen(p: any, era: number): boolean
	return era <= Progression.era(p)
end

function Progression.modelAvailable(p: any, model: string): (boolean, string?)
	local r = Formulas.robotStats(model)
	if not r then
		return false, "unknown"
	end
	if not Progression.eraOpen(p, r.era) then
		return false, "era"
	end
	if p.level < r.unlockLevel then
		return false, "level"
	end
	return true, nil
end

-- Robot ids sorted by tier.
function Progression.allModels(): { string }
	local ids = {}
	for id in Economy.robots do
		table.insert(ids, id)
	end
	table.sort(ids, function(a, b)
		return Economy.robots[a].tier < Economy.robots[b].tier
	end)
	return ids
end

function Progression.availableModels(p: any): { string }
	local out = {}
	for _, id in Progression.allModels() do
		if Progression.modelAvailable(p, id) then
			table.insert(out, id)
		end
	end
	return out
end

function Progression.feature(p: any, name: string): boolean
	local u = Economy.unlocks
	if name == "components" then
		return p.level >= u.componentsLevel
	elseif name == "research" then
		return p.level >= u.researchLevel
	elseif name == "assistants" then
		return p.level >= u.assistantsLevel
	end
	return false
end

function Progression.salvageCost(model: string): Amount
	local r = Formulas.robotStats(model)
	return { credits = r.salvageCost, components = r.salvageComponents, research = 0 }
end

return Progression
