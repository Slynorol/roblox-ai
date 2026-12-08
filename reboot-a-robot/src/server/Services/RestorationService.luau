--!strict
--[[
	RestorationService
	Server authority for the bench job (Systems/Restoration). The client
	predicts brushing and animations locally; the server decides what really
	happened and publishes the job on the plot so every client draws it.

	Actions (all require being near your own bench):
	  Clean(entries)        entries = { {patchIndex, seconds}, ... }
	  StartRepair(index)
	  PrecisionTap(index)   once per repair
	  InstallCore()
	  SkipReboot()          shortens the reboot to its short length
	  Resolve(choice, station?)  choice = sell | store | display | employ

	Brushing time is budgeted from real server time between batches, so a
	client cannot clean faster than its tools allow.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared.Config.Economy) :: any
local Formulas = require(Shared.Config.Formulas)
local GameConfig = require(Shared.Config.GameConfig)
local Restoration = require(Shared.Systems.Restoration)
local Inventory = require(Shared.Systems.Inventory)
local Collection = require(Shared.Systems.Collection)
local Progression = require(Shared.Systems.Progression)
local Validate = require(Shared.Utilities.Validate)

local RestorationService = {}

local registry: any
local lastClean: { [Player]: number } = {}
local cfg = GameConfig.Interaction

local PRESSURE_WASHER_AREA = 2.5
local WELDING_STATION_BONUS = 0.25 -- seconds added to each side of the zone
local CHOICES = { sell = true, store = true, display = true, employ = true }
local STATIONS = { bench = true, sorter = true, research = true, line = true }

function RestorationService.Init(r: any)
	registry = r
end

local function now(): number
	return workspace:GetServerTimeNow()
end

function RestorationService.publish(player: Player)
	local p = registry.PlayerDataService.get(player)
	if not p then
		return
	end
	local job = p.bench
	if not job then
		registry.PlotService.publish(player, "Bench", false)
		return
	end
	local patches = table.create(#job.patches, 0)
	for i, hp in job.patches do
		patches[i] = math.floor(hp * 100 + 0.5) / 100
	end
	local repairs = {}
	for i, r in job.repairs do
		repairs[i] = { kind = r.kind, done = r.done, perfect = r.perfect, startedAt = r.startedAt, duration = r.duration, tapped = r.tapped == true }
	end
	registry.PlotService.publish(player, "Bench", {
		uid = job.uid,
		model = job.model,
		variant = job.variant,
		state = job.state,
		stateStart = job.stateStart,
		stateDuration = job.stateDuration,
		patches = patches,
		repairs = repairs,
		bonus = job.bonus,
		result = job.result,
	})
end

-- Bench helpers employed at the workbench.
local function benchPower(p: any): number
	return Inventory.stationPower(p).bench
end

-- Runs once when the job reaches "done": rewards and Archive updates.
local function finish(player: Player, p: any, job: any)
	if job.result then
		return
	end
	local quality = Formulas.qualityFromRepairs(#job.repairs, Restoration.perfectCount(job))
	local outcome = Collection.onRestored(p, job.model, quality)
	job.variant = outcome.variant
	local value = math.floor(Formulas.saleValue(job.model, quality, p.upgrades.tool_quality or 0) * Collection.multiplier(outcome.variant))
	local xp = Formulas.xpForRestoration(value)
	local stats = Formulas.robotStats(job.model)
	local components = if Progression.feature(p, "components") then stats.components else 0
	local research = if outcome.newModel then Economy.restoration.discoveryResearch else 0
	job.result = {
		value = value,
		quality = quality,
		xp = xp,
		isNew = outcome.newModel,
		newVariant = outcome.newVariant,
		variant = outcome.variant,
		mastery = outcome.mastery,
		components = components,
		research = research,
		serial = p.nextSerial,
	}
	p.totals.restored += 1
	registry.EconomyService.grant(player, { components = components, research = research }, "restoration")
	registry.EconomyService.addXp(player, xp)
	registry.EconomyService.contractEvent(player, p, "restore", { model = job.model, quality = quality })
	registry.AnalyticsService.milestone(player, p, "first_restore")
	registry.AnalyticsService.custom(player, "restored_" .. job.model, quality)
	registry.EconomyService.sync(player)
end

-- The tutorial follows the bench: it only ever moves forward.
local TUTORIAL_FOR_STATE = { repairing = "repair", core = "core", installing = "reboot", rebooting = "reboot", done = "resolve" }

local function step(player: Player, p: any, t: number)
	local job = p.bench
	if not job then
		return
	end
	local changed = Restoration.advance(job, t)
	if job.state == "cleaning" then
		local power = benchPower(p)
		if power > 0 then
			local removed = Restoration.assistClean(job, Formulas.assistCleanRate(power) * 0.1, t)
			changed = changed or removed > 0
		end
	end
	if job.state == "done" and not job.result then
		finish(player, p, job)
		changed = true
	end
	if changed then
		local want = TUTORIAL_FOR_STATE[job.state]
		if want then
			registry.SettingsService.advanceTutorial(player, want)
		end
		RestorationService.publish(player)
	end
end

local function guard(player: Player, p: any, state: string?): any?
	local job = p.bench
	if not job then
		return nil
	end
	if state and job.state ~= state then
		return nil
	end
	if not registry.PlotService.nearBench(player) then
		registry.NetService.deny(player, "Walk back to your workbench.")
		return nil
	end
	return job
end

local function resolve(player: Player, p: any, choice: string, station: string?)
	local job = p.bench
	if not job or job.state ~= "done" or not job.result or job.rewarded then
		return
	end
	local owned = registry.EconomyService.passes(player)
	local res = job.result
	if choice == "sell" then
		job.rewarded = true
		p.totals.sold += 1
		registry.EconomyService.grant(player, { credits = res.value }, "sell_" .. job.model)
		registry.EconomyService.contractEvent(player, p, "sell")
	else
		local role = if choice == "employ" then "staff" elseif choice == "display" then "display" else "stored"
		if role == "staff" then
			local ok, why = Inventory.canStaff(p, station :: string, owned)
			if not ok then
				registry.NetService.deny(player, if why == "no_assistant_slots"
					then "No free assistant slots. Upgrade Assistant Slots first."
					elseif why == "station_full" then "That station is full."
					else "That station is not built yet.")
				return
			end
		elseif not Inventory.hasRoom(p, role, owned) then
			registry.NetService.deny(player, if role == "display" then "Your display shelf is full." else "Your storage is full. Sell or employ a robot first.")
			return
		end
		job.rewarded = true
		local rec = Inventory.create(p, job.model, job.variant, res.quality, res.value)
		rec.role = role
		if role == "staff" then
			rec.station = station
			p.totals.employed += 1
			registry.EconomyService.contractEvent(player, p, "employ")
			registry.AnalyticsService.milestone(player, p, "first_assistant")
		end
		registry.InventoryService.publish(player)
	end
	registry.AnalyticsService.milestone(player, p, "first_resolve")
	registry.AnalyticsService.custom(player, "resolve_" .. choice)
	p.bench = nil
	registry.SettingsService.advanceTutorial(player, "upgrade")
	RestorationService.publish(player)
	registry.EconomyService.sync(player)
	task.delay(0.6, registry.SalvageService.autoNext, player)
end

function RestorationService.Start()
	local Net = registry.NetService

	registry.PlayerDataService.Loaded:Connect(function(player: Player, p: any)
		if p.bench then
			Restoration.resume(p.bench, now())
			-- profiles saved before `variant` existed
			p.bench.variant = p.bench.variant or "standard"
			p.bench.rebootSeconds = p.bench.rebootSeconds or Economy.restoration.rebootSeconds
			RestorationService.publish(player)
		end
	end)
	registry.PlotService.Assigned:Connect(function(player: Player)
		local p = registry.PlayerDataService.get(player)
		if not p then
			return
		end
		if p.bench then
			RestorationService.publish(player)
		else
			task.delay(cfg.FirstDeliveryDelay, registry.SalvageService.autoNext, player)
		end
	end)

	Net.on("Clean", nil, function(player: Player, p: any, entries: any)
		if type(entries) ~= "table" or #entries == 0 or #entries > 32 then
			return
		end
		local job = guard(player, p, "cleaning")
		if not job then
			return
		end
		-- Era 2 pressure washer: one stroke cleans several patches at once
		local area = if p.researchDone.pressure_washer then PRESSURE_WASHER_AREA else 1
		local list = {}
		for _, e in entries do
			if type(e) ~= "table" or not Validate.int(e[1], 1, #job.patches) or not Validate.number(e[2], 0, cfg.CleanBatchMax) then
				return
			end
			table.insert(list, { e[1], e[2] })
		end
		local t = now()
		local last = lastClean[player] or (t - cfg.CleanBatchInterval)
		local budget = math.min(cfg.CleanBatchMax, (t - last) * cfg.CleanSlack + cfg.CleanSlackFlat) * area
		lastClean[player] = t
		local rate = Formulas.cleanRate(p.upgrades.clean_power or 0)
		local removed = Restoration.clean(job, list, rate, budget, t)
		if removed > 0 then
			registry.AnalyticsService.milestone(player, p, "first_clean")
			local want = TUTORIAL_FOR_STATE[job.state]
			if want then
				registry.SettingsService.advanceTutorial(player, want)
			end
			RestorationService.publish(player)
		end
	end)

	Net.on("StartRepair", nil, function(player: Player, p: any, index: any)
		local job = guard(player, p, "repairing")
		if not job or not Validate.int(index, 1, #job.repairs) then
			return
		end
		local dur = Formulas.repairDuration(job.model, p.upgrades.repair_speed or 0, benchPower(p))
		if Restoration.startRepair(job, index, now(), dur) then
			RestorationService.publish(player)
		end
	end)

	Net.on("PrecisionTap", nil, function(player: Player, p: any, index: any)
		local job = guard(player, p, "repairing")
		if not job or not Validate.int(index, 1, #job.repairs) then
			return
		end
		-- Era 2 welding station: a wider precision window
		local allowance = cfg.RepairLatencyAllowance + (if p.researchDone.welding_station then WELDING_STATION_BONUS else 0)
		local perfect = Restoration.tap(job, index, now(), allowance)
		Net.send(player, "RepairTap", { index = index, perfect = perfect })
		RestorationService.publish(player)
	end)

	Net.on("InstallCore", nil, function(player: Player, p: any)
		local job = guard(player, p, "core")
		if not job then
			return
		end
		local r = Economy.restoration
		local reboot = Formulas.rebootDuration(p.settings.shortReboots == true)
		if Restoration.installCore(job, now(), r.coreInstallSeconds, reboot) then
			registry.SettingsService.advanceTutorial(player, "reboot")
			RestorationService.publish(player)
		end
	end)

	Net.on("SkipReboot", nil, function(player: Player, p: any)
		local job = p.bench
		if job and Restoration.shortenReboot(job, now(), Economy.restoration.rebootSecondsShort) then
			RestorationService.publish(player)
		end
	end)

	Net.on("Resolve", nil, function(player: Player, p: any, choice: any, station: any)
		if not Validate.oneOf(choice, CHOICES) then
			return
		end
		if choice == "employ" and not Validate.oneOf(station, STATIONS) then
			return
		end
		resolve(player, p, choice, station)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastClean[player] = nil
	end)

	-- One loop for every bench on the server.
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then
			return
		end
		acc = 0
		local t = now()
		for player, p in registry.PlayerDataService.all() do
			step(player, p, t)
		end
	end)
end

-- Studio dev tools: finish the current job instantly.
function RestorationService.devFinish(player: Player)
	local p = registry.PlayerDataService.get(player)
	local job = p and p.bench
	if not job then
		return
	end
	for i in job.patches do
		job.patches[i] = 0
	end
	for _, r in job.repairs do
		r.done = true
		r.perfect = true
	end
	job.state = "done"
	job.stateStart = now()
	job.stateDuration = 0
end

return RestorationService
