--!strict
--[[
	CoopService
	The Colossus Project in the plaza: everyone on the server contributes
	Components to build a giant robot in stages. When a stage completes, every
	player who gave at least Economy.coop.minContribution to it gets the stage
	reward. After the final stage the Colossus powers up and a new build
	starts. State is per server; rewards are saved in each player's profile.

	  CoopContribute(amount)
	Replicated as attributes on workspace.Plaza.ColossusPad:
	  CoopStage, CoopProgress, CoopNeeded, CoopTop (JSON of top contributors)
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy) :: any
local Progression = require(Shared.Systems.Progression)
local Validate = require(Shared.Utilities.Validate)

local CoopService = {}

local registry: any
local coop = Economy.coop
local stage = 1
local progress = 0
local contributors: { [number]: number } = {} -- userId -> components this stage
local pad: BasePart? = nil

function CoopService.Init(r: any)
	registry = r
end

local function publish()
	if not pad then
		return
	end
	local top = {}
	for userId, amount in contributors do
		local plr = Players:GetPlayerByUserId(userId)
		table.insert(top, { n = plr and plr.DisplayName or "Builder", a = amount })
	end
	table.sort(top, function(a, b)
		return a.a > b.a
	end)
	while #top > 5 do
		table.remove(top)
	end
	pad:SetAttribute("CoopStage", stage)
	pad:SetAttribute("CoopStages", #coop.stageComponents)
	pad:SetAttribute("CoopProgress", progress)
	pad:SetAttribute("CoopNeeded", coop.stageComponents[stage])
	pad:SetAttribute("CoopTop", HttpService:JSONEncode(top))
end

local function completeStage()
	local reward = { credits = coop.rewardCredits[stage], research = coop.rewardResearch[stage] }
	for userId, amount in contributors do
		local plr = Players:GetPlayerByUserId(userId)
		if plr and amount >= coop.minContribution then
			registry.EconomyService.grant(plr, reward, "coop_stage")
			registry.NetService.send(plr, "CoopReward", { stage = stage, credits = reward.credits, research = reward.research })
		end
	end
	registry.NetService.broadcast("CoopStage", { stage = stage, final = stage >= #coop.stageComponents })
	contributors = {}
	progress = 0
	stage = if stage >= #coop.stageComponents then 1 else stage + 1
end

function CoopService.Start()
	local plaza = workspace:WaitForChild("Plaza", 10)
	pad = plaza and plaza:FindFirstChild("ColossusPad") :: BasePart?
	publish()

	registry.NetService.on("CoopContribute", nil, function(player: Player, p: any, amount: any)
		if not Validate.int(amount, coop.minContribution, 100000) then
			return
		end
		if not Progression.feature(p, "components") then
			registry.NetService.deny(player, "Components unlock at level 3.")
			return
		end
		local need = coop.stageComponents[stage] - progress
		amount = math.min(amount, need)
		if not registry.EconomyService.spend(player, { components = amount }, "coop") then
			return
		end
		progress += amount
		contributors[player.UserId] = (contributors[player.UserId] or 0) + amount
		registry.AnalyticsService.custom(player, "coop_contribute", amount)
		if progress >= coop.stageComponents[stage] then
			completeStage()
		end
		publish()
	end)
end

return CoopService
