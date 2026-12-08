--!strict
--[[
	Restoration
	The bench job state machine. Pure functions over a plain table so the
	server can save it and tests can drive it with fake clocks.

	States, in order:
	  delivering   salvage slides down the chute (timed)
	  cleaning     rust patches have hp; brushing removes hp
	  repairing    each repair is started, runs for its duration, can be tapped
	               once inside the precision zone for a Perfect
	  core         waiting for the player to install the power core
	  installing   core install animation (timed)
	  rebooting    signature reboot (timed, may be shortened)
	  done         waiting for Sell / Collect / Employ

	Times are server seconds (workspace:GetServerTimeNow on the server).
]]

local Economy = require(script.Parent.Parent.Config.Economy) :: any

local Restoration = {}

export type Repair = {
	kind: string,
	done: boolean,
	perfect: boolean,
	startedAt: number?,
	duration: number?,
	tapped: boolean?,
}

export type Job = {
	uid: string,
	model: string,
	variant: string,
	state: string,
	stateStart: number,
	stateDuration: number,
	patches: { number },
	repairs: { Repair },
	bonus: boolean,
	rebootSeconds: number,
	result: any?,
	rewarded: boolean,
}

Restoration.States = { "delivering", "cleaning", "repairing", "core", "installing", "rebooting", "done" }

local TIMED = { delivering = true, installing = true, rebooting = true }

function Restoration.isTimed(state: string): boolean
	return TIMED[state] == true
end

function Restoration.newJob(
	uid: string,
	model: string,
	patchCount: number,
	repairKinds: { string },
	now: number,
	deliverySeconds: number,
	bonus: boolean
): Job
	local patches = table.create(patchCount, Economy.restoration.patchHp)
	local repairs = {}
	for _, kind in repairKinds do
		table.insert(repairs, { kind = kind, done = false, perfect = false })
	end
	return {
		uid = uid,
		model = model,
		variant = "standard",
		state = "delivering",
		stateStart = now,
		stateDuration = deliverySeconds,
		patches = patches,
		repairs = repairs,
		bonus = bonus,
		rebootSeconds = Economy.restoration.rebootSeconds,
		result = nil,
		rewarded = false,
	}
end

local function enter(job: Job, state: string, now: number, duration: number?)
	job.state = state
	job.stateStart = now
	job.stateDuration = duration or 0
end

function Restoration.remainingRust(job: Job): number
	local total = 0
	for _, hp in job.patches do
		total += math.max(0, hp)
	end
	return total
end

function Restoration.cleanFraction(job: Job): number
	local maxHp = #job.patches * Economy.restoration.patchHp
	if maxHp <= 0 then
		return 1
	end
	return 1 - Restoration.remainingRust(job) / maxHp
end

local function allRepaired(job: Job): boolean
	for _, r in job.repairs do
		if not r.done then
			return false
		end
	end
	return true
end

local function afterCleaning(job: Job, now: number)
	if allRepaired(job) then
		enter(job, "core", now)
	else
		enter(job, "repairing", now)
	end
end

-- Moves timed states forward. Returns true when anything changed.
function Restoration.advance(job: Job, now: number): boolean
	local changed = false
	-- loop so a long gap (e.g. a slow frame) can pass several timed states
	for _ = 1, 8 do
		local s = job.state
		if s == "repairing" then
			for _, r in job.repairs do
				if not r.done and r.startedAt and r.duration and now >= r.startedAt + r.duration then
					r.done = true
					changed = true
				end
			end
			if allRepaired(job) then
				enter(job, "core", now)
				changed = true
			end
			break
		elseif TIMED[s] and now >= job.stateStart + job.stateDuration then
			local endedAt = job.stateStart + job.stateDuration
			if s == "delivering" then
				enter(job, "cleaning", endedAt)
				if Restoration.remainingRust(job) <= 0 then
					afterCleaning(job, endedAt)
				end
			elseif s == "installing" then
				enter(job, "rebooting", endedAt, job.rebootSeconds)
			elseif s == "rebooting" then
				enter(job, "done", endedAt)
			end
			changed = true
		else
			break
		end
	end
	return changed
end

--[[
	Applies a batch of brushing. `entries` is an array of { index, seconds }
	pairs (never a sparse table: those do not survive remotes). The total
	seconds are capped at `budget`, the time the server allows for this batch.
	Returns hp removed and the seconds actually used.
]]
function Restoration.clean(job: Job, entries: { { number } }, rate: number, budget: number, now: number): (number, number)
	if job.state ~= "cleaning" then
		return 0, 0
	end
	local removed, used = 0, 0
	for _, e in entries do
		local index, secs = e[1], e[2]
		local hp = job.patches[index]
		if hp == nil or hp <= 0 then
			continue
		end
		secs = math.min(secs, budget - used)
		if secs <= 0 then
			break
		end
		local take = math.min(hp, secs * rate)
		job.patches[index] = hp - take
		if job.patches[index] < 1e-3 then
			job.patches[index] = 0
		end
		removed += take
		used += if rate > 0 then take / rate else secs
	end
	if Restoration.remainingRust(job) <= 0 then
		afterCleaning(job, now)
	end
	return removed, used
end

-- Bench assistants scrub the dirtiest-first patch on their own.
function Restoration.assistClean(job: Job, hp: number, now: number): number
	if job.state ~= "cleaning" or hp <= 0 then
		return 0
	end
	local removed = 0
	for i, v in job.patches do
		if v > 0 then
			local take = math.min(v, hp - removed)
			job.patches[i] = v - take
			if job.patches[i] < 1e-3 then
				job.patches[i] = 0
			end
			removed += take
			if removed >= hp then
				break
			end
		end
	end
	if Restoration.remainingRust(job) <= 0 then
		afterCleaning(job, now)
	end
	return removed
end

function Restoration.activeRepair(job: Job): number?
	for i, r in job.repairs do
		if not r.done and r.startedAt then
			return i
		end
	end
	return nil
end

function Restoration.startRepair(job: Job, index: number, now: number, duration: number): (boolean, string?)
	if job.state ~= "repairing" then
		return false, "not_repairing"
	end
	local r = job.repairs[index]
	if not r then
		return false, "no_repair"
	end
	if r.done or r.startedAt then
		return false, "already_started"
	end
	if Restoration.activeRepair(job) then
		return false, "busy"
	end
	r.startedAt = now
	r.duration = duration
	return true, nil
end

-- Where the precision zone sits, as a fraction of the repair's duration.
function Restoration.precisionZone(): (number, number)
	local r = Economy.restoration
	return r.precisionZoneStart, r.precisionZoneEnd
end

-- One tap per repair. Returns true for a Perfect.
function Restoration.tap(job: Job, index: number, now: number, latency: number): boolean
	local r = job.repairs[index]
	if job.state ~= "repairing" or not r or r.done or r.tapped or not r.startedAt or not r.duration then
		return false
	end
	r.tapped = true
	local zs, ze = Restoration.precisionZone()
	local tol = Economy.restoration.precisionTolerance + latency / r.duration
	local progress = (now - r.startedAt) / r.duration
	r.perfect = progress >= zs - tol and progress <= ze + tol
	return r.perfect
end

function Restoration.perfectCount(job: Job): number
	local n = 0
	for _, r in job.repairs do
		if r.perfect then
			n += 1
		end
	end
	return n
end

function Restoration.installCore(job: Job, now: number, installSeconds: number, rebootSeconds: number): boolean
	if job.state ~= "core" then
		return false
	end
	job.rebootSeconds = rebootSeconds
	enter(job, "installing", now, installSeconds)
	return true
end

-- Skipping only shortens the reboot to its short length, never below it.
function Restoration.shortenReboot(job: Job, now: number, shortSeconds: number): boolean
	if job.state ~= "rebooting" then
		return false
	end
	local elapsed = now - job.stateStart
	local target = math.max(shortSeconds, elapsed)
	if target < job.stateDuration then
		job.stateDuration = target
		return true
	end
	return false
end

-- After a server restart timed states restart from now; repair progress
-- that was mid-way is reset so a precision tap is never judged on old time.
function Restoration.resume(job: Job, now: number)
	if TIMED[job.state] then
		job.stateStart = now
	end
	for _, r in job.repairs do
		if not r.done then
			r.startedAt = nil
			r.duration = nil
			r.tapped = nil
			r.perfect = false
		end
	end
end

return Restoration
