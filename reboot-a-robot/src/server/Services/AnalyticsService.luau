--!strict
--[[
	AnalyticsService (wrapper)
	Server-validated gameplay analytics through Roblox's AnalyticsService.
	Only gameplay events are recorded: no chat, names or personal data.
	Calls are wrapped in pcall so analytics can never break gameplay.

	Onboarding funnel (each step logged once per player, ever):
	  1 tutorial_started  2 first_clean  3 first_restore  4 first_resolve
	  5 first_upgrade     6 first_assistant  7 first_automation  8 era_2
]]

local RobloxAnalytics = game:GetService("AnalyticsService")

local Analytics = {}

local FUNNEL = {
	tutorial_started = 1,
	first_clean = 2,
	first_restore = 3,
	first_resolve = 4,
	first_upgrade = 5,
	first_assistant = 6,
	first_automation = 7,
	era_2 = 8,
}

function Analytics.Init(_r: any) end
function Analytics.Start() end

local function safe(fn: () -> ())
	local ok, err = pcall(fn)
	if not ok then
		warn("[Analytics] " .. tostring(err))
	end
end

-- Logs a funnel step the first time the player reaches it.
function Analytics.milestone(player: Player, profile: any, name: string)
	if profile.firsts[name] then
		return
	end
	profile.firsts[name] = true
	local step = FUNNEL[name]
	if step then
		safe(function()
			RobloxAnalytics:LogOnboardingFunnelStepEvent(player, step, name)
		end)
	end
end

-- flow: "source" | "sink"; currency: "Credits" | "Components" | "ResearchData"
function Analytics.economy(player: Player, flow: string, currency: string, amount: number, balance: number, reason: string)
	if amount <= 0 then
		return
	end
	safe(function()
		local flowType = if flow == "source" then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
		local tx = if flow == "source" then Enum.AnalyticsEconomyTransactionType.Gameplay else Enum.AnalyticsEconomyTransactionType.Shop
		RobloxAnalytics:LogEconomyEvent(player, flowType, currency, amount, balance, tx.Name, reason)
	end)
end

function Analytics.progression(player: Player, path: string, status: string, level: number?)
	safe(function()
		local s = if status == "complete" then Enum.AnalyticsProgressionType.Complete else Enum.AnalyticsProgressionType.Start
		RobloxAnalytics:LogProgressionEvent(player, path, s, level)
	end)
end

function Analytics.custom(player: Player, name: string, value: number?)
	safe(function()
		RobloxAnalytics:LogCustomEvent(player, name, value or 1)
	end)
end

return Analytics
