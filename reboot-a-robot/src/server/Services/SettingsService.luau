--!strict
--[[
	SettingsService
	Saved player settings (audio, accessibility, reboot length) and the
	tutorial step. The tutorial is contextual: the server advances it when
	the player actually does each thing, and it can be skipped at any time.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProfileSchema = require(Shared.Systems.ProfileSchema)
local Validate = require(Shared.Utilities.Validate)

local SettingsService = {}

local registry: any

SettingsService.TutorialSteps = { "clean", "repair", "core", "reboot", "resolve", "upgrade", "salvage", "done" }
local rank: { [string]: number } = {}
for i, s in SettingsService.TutorialSteps do
	rank[s] = i
end

local GRAPHICS = { Auto = true, Low = true, High = true }

function SettingsService.Init(r: any)
	registry = r
end

-- Moves the tutorial forward to `step`; never backward.
function SettingsService.advanceTutorial(player: Player, step: string)
	local p = registry.PlayerDataService.get(player)
	if not p or p.tutorial.done or not rank[step] then
		return
	end
	if (rank[p.tutorial.step] or 1) >= rank[step] then
		return
	end
	p.tutorial.step = step
	if step == "done" then
		p.tutorial.done = true
		registry.AnalyticsService.custom(player, "tutorial_complete")
	end
	registry.AnalyticsService.custom(player, "tutorial_" .. step)
	registry.NetService.send(player, "Tutorial", p.tutorial)
end

function SettingsService.Start()
	local Net = registry.NetService
	local defaults = ProfileSchema.defaultSettings()

	registry.PlayerDataService.Loaded:Connect(function(player: Player, p: any)
		if not p.tutorial.done and p.tutorial.step == "clean" then
			registry.AnalyticsService.milestone(player, p, "tutorial_started")
		end
	end)

	Net.on("SetSettings", nil, function(player: Player, p: any, changes: any)
		if type(changes) ~= "table" then
			return
		end
		local n = 0
		for key, value in changes do
			n += 1
			if n > 16 or type(key) ~= "string" then
				return
			end
			local default = defaults[key]
			if default == nil or type(value) ~= type(default) then
				continue
			end
			if type(value) == "number" then
				if not Validate.number(value, 0, 1) then
					continue
				end
			elseif key == "graphics" and not GRAPHICS[value] then
				continue
			end
			p.settings[key] = value
		end
	end)

	Net.on("SkipTutorial", nil, function(player: Player, p: any)
		if not p.tutorial.done then
			p.tutorial.done = true
			p.tutorial.step = "done"
			registry.AnalyticsService.custom(player, "tutorial_skipped")
			Net.send(player, "Tutorial", p.tutorial)
		end
	end)

	Net.on("RestartTutorial", nil, function(player: Player, p: any)
		p.tutorial.done = false
		p.tutorial.step = if p.bench then "clean" else "salvage"
		Net.send(player, "Tutorial", p.tutorial)
	end)
end

return SettingsService
