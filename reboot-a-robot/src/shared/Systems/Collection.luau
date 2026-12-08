--!strict
--[[
	Collection
	Blueprint Archive discovery, mastery and deterministic variants.

	Every variant is earned by play, never by chance and never by purchase:
	  first_three_star  the first 3-star restoration of a model
	  mastery           the Nth restoration of a model
	  perfect_streak    N 3-star restorations of a model in a row
	Some also need research (variant_lab). Each variant is awarded once per
	model: the robot that earns it comes off the bench in that finish. When
	several are earned at once the most valuable is awarded now and the rest
	on the following restorations, because their conditions still hold.
]]

local Economy = require(script.Parent.Parent.Config.Economy) :: any

local Collection = {}

local byId: { [string]: any } = {}
for _, v in Economy.variants do
	byId[v.id] = v
end

Collection.Variants = Economy.variants

function Collection.variantDef(id: string): any?
	return byId[id]
end

function Collection.multiplier(variant: string): number
	local v = byId[variant]
	return if v then v.multiplier else 1
end

function Collection.key(model: string, variant: string): string
	return model .. "/" .. variant
end

function Collection.hasVariant(p: any, model: string, variant: string): boolean
	return p.discovered[Collection.key(model, variant)] == true
end

local function ruleMet(p: any, v: any, model: string, quality: number): boolean
	if v.requiresResearch ~= "" and not p.researchDone[v.requiresResearch] then
		return false
	end
	local mastery = p.mastery[model] or 0
	if v.rule == "first_three_star" then
		return quality >= 3
	elseif v.rule == "mastery" then
		return mastery >= v.count
	elseif v.rule == "perfect_streak" then
		return (p.streaks[model] or 0) >= v.count
	end
	return false
end

export type Outcome = { variant: string, newModel: boolean, newVariant: boolean, mastery: number }

-- Call once per finished restoration, before the robot record is created.
function Collection.onRestored(p: any, model: string, quality: number): Outcome
	local newModel = p.discovered[model] ~= true
	p.discovered[model] = true
	p.mastery[model] = (p.mastery[model] or 0) + 1
	p.streaks[model] = if quality >= 3 then (p.streaks[model] or 0) + 1 else 0
	local best: any = nil
	for _, v in Economy.variants do
		if not Collection.hasVariant(p, model, v.id) and ruleMet(p, v, model, quality) then
			if best == nil or v.multiplier > best.multiplier then
				best = v
			end
		end
	end
	local variant = "standard"
	if best then
		variant = best.id
		p.discovered[Collection.key(model, variant)] = true
	end
	return { variant = variant, newModel = newModel, newVariant = best ~= nil, mastery = p.mastery[model] }
end

-- Archive progress: discovered models of an era / total models of that era.
function Collection.eraProgress(p: any, era: number): (number, number)
	local have, total = 0, 0
	for id, r in Economy.robots do
		if r.era == era then
			total += 1
			if p.discovered[id] then
				have += 1
			end
		end
	end
	return have, total
end

function Collection.allEraDiscovered(p: any, era: number): boolean
	local have, total = Collection.eraProgress(p, era)
	return total > 0 and have >= total
end

return Collection
