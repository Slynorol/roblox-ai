--!strict
--[[
	Research
	The research tree: node text for the UI and the rules for unlocking.
	Costs and requirements live in Economy.json.
]]

local Economy = require(script.Parent.Parent.Config.Economy) :: any
local Formulas = require(script.Parent.Parent.Config.Formulas)
local Collection = require(script.Parent.Collection)

local Research = {}

Research.Info = {
	parts_sorter = { name = "Parts Sorter", text = "Builds the sorting station. Employed robots there turn scrap into Components." },
	research_desk = { name = "Research Desk", text = "Builds the research desk. Employed robots there produce Research Data." },
	restoration_line = { name = "Restoration Line", text = "Builds a small automated line. Employed robots restore simple robots on their own and earn Credits." },
	line_tier_2 = { name = "Line Upgrade", text = "The restoration line can handle two more tiers of robot." },
	variant_lab = { name = "Variant Lab", text = "Lets you earn Neon, Prototype, Golden and Holographic variants." },
	industrial_licence = { name = "Industrial Licence", text = "Opens Era 2: Industrial Revolution. Needs every Era 1 robot in your Archive." },
	pressure_washer = { name = "Pressure Washer", text = "Era 2 tool: brushing cleans every patch it touches, not just one." },
	welding_station = { name = "Welding Station", text = "Era 2 tool: widens the precision zone for Perfect repairs." },
	automated_sorter = { name = "Automated Sorter", text = "Era 2 tool: Credits from the line arrive 25% faster." },
} :: { [string]: { name: string, text: string } }

function Research.list(): { any }
	return Economy.research
end

function Research.cost(id: string): { credits: number, components: number, research: number }
	local r = Formulas.researchDef(id)
	return { credits = r.credits, components = r.components, research = r.rd }
end

function Research.canResearch(p: any, id: string): (boolean, string?)
	local r = Formulas.researchDef(id)
	if not r then
		return false, "unknown"
	end
	if p.researchDone[id] then
		return false, "done"
	end
	if p.level < r.requiresLevel then
		return false, "level"
	end
	for _, req in r.requires do
		if not p.researchDone[req] then
			return false, "requires"
		end
	end
	if r.requiresAllEraDiscovered and not Collection.allEraDiscovered(p, r.requiresAllEraDiscovered) then
		return false, "archive"
	end
	return true, nil
end

return Research
