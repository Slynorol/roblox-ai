--!strict
--[[
	Server bootstrap.
	Services are ModuleScripts with Init(registry) and Start(). Every service is
	required first, then Init runs for all of them (no cross-service calls),
	then Start runs in this fixed order. Services reach each other through the
	registry instead of requiring each other, so there are no require cycles
	and start-up order is explicit.
]]

local Services = script.Parent:WaitForChild("Services")

local ORDER = {
	"AnalyticsService",
	"NetService",
	"PlayerDataService",
	"WorldService",
	"PlotService",
	"MonetizationService",
	"EconomyService",
	"SettingsService",
	"InventoryService",
	"SalvageService",
	"RestorationService",
	"UpgradeService",
	"ResearchService",
	"ContractService",
	"AutomationService",
	"CoopService",
	"DevService",
}

local registry: { [string]: any } = {}
for _, name in ORDER do
	registry[name] = require(Services:WaitForChild(name)) :: any
end
for _, name in ORDER do
	local ok, err = pcall(registry[name].Init, registry)
	if not ok then
		error(("[Boot] %s.Init failed: %s"):format(name, tostring(err)))
	end
end
for _, name in ORDER do
	local ok, err = pcall(registry[name].Start)
	if not ok then
		error(("[Boot] %s.Start failed: %s"):format(name, tostring(err)))
	end
end

print("[Boot] Reboot a Robot! server ready.")
