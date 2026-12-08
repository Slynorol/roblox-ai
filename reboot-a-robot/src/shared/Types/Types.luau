--!strict
--[[
	Shared types. Profiles are plain tables so they can be saved directly;
	these types document their shape for the rest of the code.
]]

export type RobotRecord = {
	uid: string, -- server generated, "R" .. serial
	model: string,
	variant: string,
	quality: number, -- 1..3 stars
	value: number, -- sale value fixed at completion
	role: string, -- "stored" | "display" | "staff"
	station: string?, -- set when role == "staff"
}

export type Repair = {
	kind: string,
	done: boolean,
	perfect: boolean,
	startedAt: number?,
	duration: number?,
	tapped: boolean?,
}

export type BenchJob = {
	uid: string,
	model: string,
	variant: string,
	state: string,
	stateStart: number,
	stateDuration: number,
	patches: { number }, -- rust hp per patch
	repairs: { Repair },
	bonus: boolean,
	rebootSeconds: number,
	result: { value: number, quality: number, xp: number, isNew: boolean }?,
	rewarded: boolean,
}

export type Profile = {
	schema: number,
	credits: number,
	components: number,
	research: number,
	level: number,
	xp: number,
	upgrades: { [string]: number },
	researchDone: { [string]: boolean },
	discovered: { [string]: boolean },
	mastery: { [string]: number },
	streaks: { [string]: number }, -- consecutive 3-star restorations per model
	robots: { [string]: RobotRecord },
	nextSerial: number,
	bench: BenchJob?,
	lastSalvage: string,
	totals: { [string]: number },
	contracts: { progress: { [string]: number }, claimed: { [string]: boolean } },
	tutorial: { step: string, done: boolean },
	settings: { [string]: any },
	flags: { [string]: boolean },
	firsts: { [string]: boolean },
	discoveryCounter: number,
	lastProductionTime: number,
	receipts: { [string]: number },
	createdAt: number,
}

return {}
