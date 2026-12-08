--!strict
--[[
	ResearchService
	Research(id): unlocks a research node (stations, eras, tools).
	Spends Credits, Components and Research Data together or not at all.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Research = require(Shared.Systems.Research)
local Validate = require(Shared.Utilities.Validate)

local ResearchService = {}

local registry: any

local REASONS = {
	level = "Reach a higher level first.",
	requires = "Finish the earlier research first.",
	archive = "Restore every robot of this era first (see the Archive).",
	done = "Already researched.",
}

function ResearchService.Init(r: any)
	registry = r
end

function ResearchService.Start()
	local Net = registry.NetService
	Net.on("Research", nil, function(player: Player, p: any, id: any)
		if not Validate.id(id) then
			return
		end
		local ok, why = Research.canResearch(p, id)
		if not ok then
			if why and REASONS[why] then
				Net.deny(player, REASONS[why])
			end
			return
		end
		if not registry.EconomyService.spend(player, Research.cost(id), "research_" .. id) then
			return
		end
		p.researchDone[id] = true
		registry.AnalyticsService.custom(player, "research_" .. id)
		if id == "industrial_licence" then
			registry.AnalyticsService.milestone(player, p, "era_2")
			registry.AnalyticsService.progression(player, "era_2", "start")
		end
		Net.send(player, "Researched", { id = id })
		registry.EconomyService.sync(player)
		registry.EconomyService.publishWorkshop(player)
	end)
end

return ResearchService
