--!strict
--[[
	GameConfig
	Non-balance settings: persistence, networking limits, interaction rules,
	world layout constants and developer switches.
]]

local RunService = game:GetService("RunService")

local GameConfig = {}

GameConfig.Persistence = {
	StoreName = "RebootARobot_Profiles_v1",
	DevStoreName = "RebootARobot_Profiles_DEV_v1", -- used whenever the game runs in Studio
	SchemaVersion = 2,
	AutosaveInterval = 90,
	SessionLockTimeout = 30 * 60, -- a lock older than this is treated as abandoned
	LoadAttempts = 5,
	SaveAttempts = 5,
	-- Studio-only: keep profiles in memory so testing never touches saved data.
	-- Set to false (and enable Studio API access) to test real DataStores.
	UseMockDataInStudio = true,
}

-- Token bucket per action: tokens refill at `rate` per second up to `burst`.
GameConfig.RateLimits = {
	Default = { rate = 4, burst = 8 },
	Clean = { rate = 12, burst = 20 },
	StartRepair = { rate = 4, burst = 6 },
	PrecisionTap = { rate = 4, burst = 6 },
	RequestSalvage = { rate = 2, burst = 4 },
	SetSettings = { rate = 2, burst = 5 },
	Dev = { rate = 10, burst = 20 },
}

GameConfig.Interaction = {
	MaxBenchDistance = 28, -- studs from the bench for bench actions
	CleanBatchInterval = 0.12, -- client send cadence for cleaning
	CleanSlack = 1.3, -- server accepts this multiple of real elapsed time
	CleanSlackFlat = 0.12, -- plus this many seconds of latency per batch
	CleanBatchMax = 0.75, -- never more than this many seconds per batch
	RepairLatencyAllowance = 0.18, -- seconds added either side of the precision zone
	FirstDeliveryDelay = 1.0, -- new players get a Tin Bot this soon after spawning
}

GameConfig.Automation = {
	TickInterval = 0.5,
}

GameConfig.MaxPlayers = 8

-- Developer tools exist only in Studio. They are never available to players.
GameConfig.DevToolsInStudio = true
GameConfig.RunTestsInStudio = false

function GameConfig.devToolsEnabled(): boolean
	return RunService:IsStudio() and GameConfig.DevToolsInStudio
end

return GameConfig
