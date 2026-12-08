--!strict
--[[
	Robot definitions
	Every robot is data: identity, Archive text, specialty, personality and a
	procedural model made of primitive parts. Nothing here creates instances;
	RobotBuilder turns a definition into a rig on the client.

	Authoring space: origin at the robot's feet, +Y up, the robot faces -Z.
	Part positions are written in robot space; each part belongs to a group
	(Base, Body, Head, ArmL, ArmR, Antenna, Extra) whose pivot is the joint it
	rotates around. Groups chain: Body -> Base, Head/ArmL/ArmR -> Body,
	Antenna -> Head.

	Part roles pick colours from the palette:
	  p primary, s secondary, a accent, d dark, m metal, e eye, g glow
	Economy numbers (value, costs, power) live in Economy.json.
]]

local Economy = require(script.Parent.Parent.Config.Economy) :: any

export type PartSpec = {
	shape: string, -- "Block" | "Ball" | "Cylinder" | "Wedge"
	size: Vector3,
	cf: CFrame, -- robot space
	role: string,
	material: Enum.Material?,
	noRust: boolean?,
	name: string?,
}

export type GroupSpec = {
	name: string,
	parent: string?, -- nil = attached to the root
	pivot: CFrame, -- robot space
	broken: CFrame?, -- extra pose while the robot is broken (pivot space)
	parts: { PartSpec },
}

export type RepairSpec = {
	kind: string, -- "screws" | "limb" | "gear" | "circuit" | "cable" | "weld"
	group: string,
	at: CFrame, -- robot space; where the repair happens
	label: string,
}

export type RobotDef = {
	id: string,
	serial: string,
	name: string,
	era: number,
	tier: number,
	class: string,
	station: string, -- specialty station
	ability: string,
	description: string,
	personality: string, -- reboot/idle flourish, see AnimationController
	palette: { [string]: Color3 },
	groups: { GroupSpec },
	patchCount: number,
	repairs: { RepairSpec },
	core: CFrame, -- robot space, where the power core locks in
	coreGroup: string,
	height: number,
	stats: any,
}

local rad = math.rad

-- Geometry helpers (robot space) ---------------------------------------------------

local function block(size: Vector3, pos: Vector3, role: string, rot: CFrame?, extra: { [string]: any }?): PartSpec
	local p: any = { shape = "Block", size = size, cf = CFrame.new(pos) * (rot or CFrame.identity), role = role }
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	return p
end

local function ball(d: number, pos: Vector3, role: string, extra: { [string]: any }?): PartSpec
	local p: any = { shape = "Ball", size = Vector3.new(d, d, d), cf = CFrame.new(pos), role = role }
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	return p
end

-- Cylinder standing upright (Roblox cylinders run along X).
local function cylY(h: number, d: number, pos: Vector3, role: string, extra: { [string]: any }?): PartSpec
	local p: any = { shape = "Cylinder", size = Vector3.new(h, d, d), cf = CFrame.new(pos) * CFrame.Angles(0, 0, rad(90)), role = role }
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	return p
end

local function cylX(len: number, d: number, pos: Vector3, role: string, extra: { [string]: any }?): PartSpec
	local p: any = { shape = "Cylinder", size = Vector3.new(len, d, d), cf = CFrame.new(pos), role = role }
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	return p
end

local function cylZ(len: number, d: number, pos: Vector3, role: string, extra: { [string]: any }?): PartSpec
	local p: any = { shape = "Cylinder", size = Vector3.new(len, d, d), cf = CFrame.new(pos) * CFrame.Angles(0, rad(90), 0), role = role }
	if extra then
		for k, v in extra do
			p[k] = v
		end
	end
	return p
end

local function wedge(size: Vector3, pos: Vector3, role: string, rot: CFrame?): PartSpec
	return { shape = "Wedge", size = size, cf = CFrame.new(pos) * (rot or CFrame.identity), role = role }
end

local function eye(d: number, pos: Vector3): PartSpec
	return { shape = "Ball", size = Vector3.new(d, d, d * 0.5), cf = CFrame.new(pos), role = "e", noRust = true, name = "Eye" }
end

local function mirrorX(parts: { PartSpec }): { PartSpec }
	local out = {}
	for _, p in parts do
		local c = table.clone(p) :: any
		local pos = p.cf.Position
		local rx, ry, rz = p.cf:ToEulerAnglesXYZ()
		c.cf = CFrame.new(-pos.X, pos.Y, pos.Z) * CFrame.fromEulerAnglesXYZ(rx, -ry, -rz)
		table.insert(out, c)
	end
	return out
end

local function group(name: string, parent: string?, pivot: Vector3, parts: { PartSpec }, broken: CFrame?): GroupSpec
	return { name = name, parent = parent, pivot = CFrame.new(pivot), broken = broken, parts = parts }
end

local function repair(kind: string, groupName: string, at: Vector3, label: string): RepairSpec
	return { kind = kind, group = groupName, at = CFrame.new(at), label = label }
end

local defs: { RobotDef } = {}

local function add(d: any)
	d.stats = Economy.robots[d.id]
	assert(d.stats, "Economy.json has no entry for " .. d.id)
	table.insert(defs, d)
end

--[[ ERA 1: SCRAPYARD TECHNOLOGY ]]

-- Tin Bot: a cheerful can on stubby legs with one antenna.
do
	local arm = {
		cylY(1.1, 0.42, Vector3.new(-1.35, 2.05, 0), "m"),
		ball(0.6, Vector3.new(-1.35, 1.4, 0), "d"),
	}
	add({
		id = "tin_bot",
		serial = "SCR-001",
		name = "Tin Bot",
		era = 1,
		tier = 1,
		class = "Utility",
		station = "sorter",
		ability = "Sorts loose scrap into Components.",
		description = "A cheerful little can-on-legs. Built in their thousands, rarely loved, always loyal.",
		personality = "bounce",
		palette = {
			p = Color3.fromRGB(176, 186, 196),
			s = Color3.fromRGB(70, 150, 200),
			a = Color3.fromRGB(255, 190, 70),
			d = Color3.fromRGB(46, 50, 58),
			m = Color3.fromRGB(130, 136, 146),
			e = Color3.fromRGB(120, 230, 255),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 0.9, 0), {
				block(Vector3.new(0.6, 0.9, 0.7), Vector3.new(-0.5, 0.45, 0), "d"),
				block(Vector3.new(0.6, 0.9, 0.7), Vector3.new(0.5, 0.45, 0), "d"),
				block(Vector3.new(0.8, 0.3, 1.1), Vector3.new(-0.5, 0.15, -0.15), "m"),
				block(Vector3.new(0.8, 0.3, 1.1), Vector3.new(0.5, 0.15, -0.15), "m"),
			}),
			group("Body", "Base", Vector3.new(0, 0.95, 0), {
				cylY(2.2, 2.3, Vector3.new(0, 2.0, 0), "p"),
				cylY(0.25, 2.4, Vector3.new(0, 1.05, 0), "s"),
				cylY(0.25, 2.4, Vector3.new(0, 2.95, 0), "s"),
				block(Vector3.new(0.9, 0.6, 0.15), Vector3.new(0, 2.1, -1.15), "a", nil, { name = "ChestPlate" }),
			}, CFrame.Angles(rad(12), 0, rad(-6))),
			group("Head", "Body", Vector3.new(0, 3.1, 0), {
				ball(1.9, Vector3.new(0, 3.45, 0), "p"),
				block(Vector3.new(1.5, 0.55, 0.3), Vector3.new(0, 3.55, -0.78), "d", nil, { noRust = true, name = "Visor" }),
				eye(0.38, Vector3.new(-0.33, 3.58, -0.92)),
				eye(0.38, Vector3.new(0.33, 3.58, -0.92)),
			}, CFrame.Angles(rad(28), rad(14), 0)),
			group("Antenna", "Head", Vector3.new(0, 4.35, 0), {
				cylY(0.8, 0.12, Vector3.new(0, 4.7, 0), "m"),
				ball(0.32, Vector3.new(0, 5.15, 0), "g", { noRust = true, name = "Tip" }),
			}, CFrame.Angles(0, 0, rad(-50))),
			group("ArmL", "Body", Vector3.new(-1.35, 2.6, 0), arm, CFrame.Angles(0, 0, rad(-22))),
			group("ArmR", "Body", Vector3.new(1.35, 2.6, 0), mirrorX(arm)),
		},
		patchCount = 6,
		repairs = {
			repair("limb", "ArmR", Vector3.new(1.35, 2.0, 0), "Reattach the arm"),
		},
		core = CFrame.new(0, 2.1, -1.2),
		coreGroup = "Body",
		height = 5.2,
	})
end

-- Roller Bot: balances on one fat wheel, periscope head.
do
	local arm = {
		cylX(0.9, 0.3, Vector3.new(-1.45, 2.9, 0), "m"),
		block(Vector3.new(0.35, 0.35, 0.6), Vector3.new(-1.95, 2.9, -0.1), "a"),
	}
	add({
		id = "roller_bot",
		serial = "SCR-014",
		name = "Roller Bot",
		era = 1,
		tier = 2,
		class = "Courier",
		station = "line",
		ability = "Rolls parts along the restoration line.",
		description = "Balances on one fat wheel and refuses to admit it ever wobbles.",
		personality = "spin",
		palette = {
			p = Color3.fromRGB(226, 120, 64),
			s = Color3.fromRGB(240, 220, 180),
			a = Color3.fromRGB(70, 190, 200),
			d = Color3.fromRGB(40, 40, 46),
			m = Color3.fromRGB(150, 150, 160),
			e = Color3.fromRGB(255, 220, 120),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 0.9, 0), {
				cylX(1.1, 1.8, Vector3.new(0, 0.9, 0), "d", { name = "Wheel" }),
				cylX(1.2, 0.8, Vector3.new(0, 0.9, 0), "m", { noRust = true }),
				block(Vector3.new(1.5, 0.4, 1.0), Vector3.new(0, 1.85, 0), "s"),
			}),
			group("Body", "Base", Vector3.new(0, 2.0, 0), {
				ball(2.6, Vector3.new(0, 3.0, 0), "p"),
				cylY(0.3, 2.7, Vector3.new(0, 3.0, 0), "s"),
				block(Vector3.new(1.0, 0.7, 0.2), Vector3.new(0, 2.6, -1.2), "a", nil, { name = "Hatch" }),
			}, CFrame.Angles(rad(-16), 0, rad(10))),
			group("Head", "Body", Vector3.new(0, 4.2, 0), {
				cylY(1.1, 0.5, Vector3.new(0, 4.75, 0), "m"),
				block(Vector3.new(1.2, 0.8, 1.0), Vector3.new(0, 5.6, -0.15), "s"),
				cylZ(0.5, 0.7, Vector3.new(0, 5.6, -0.8), "d", { noRust = true }),
				eye(0.5, Vector3.new(0, 5.6, -1.05)),
			}, CFrame.Angles(rad(40), 0, 0)),
			group("ArmL", "Body", Vector3.new(-1.1, 2.9, 0), arm, CFrame.Angles(0, 0, rad(-30))),
			group("ArmR", "Body", Vector3.new(1.1, 2.9, 0), mirrorX(arm), CFrame.Angles(0, 0, rad(30))),
		},
		patchCount = 7,
		repairs = {
			repair("screws", "Body", Vector3.new(0, 2.6, -1.3), "Tighten the hatch"),
			repair("gear", "Base", Vector3.new(0.7, 0.9, 0), "Replace the hub gear"),
		},
		core = CFrame.new(0, 3.2, -1.25),
		coreGroup = "Body",
		height = 6.0,
	})
end

-- Bolt Bot: lanky and earnest with a wrench hand and a visor.
do
	local leg = {
		block(Vector3.new(0.45, 1.8, 0.45), Vector3.new(-0.55, 1.1, 0), "m"),
		block(Vector3.new(0.8, 0.35, 1.0), Vector3.new(-0.55, 0.18, -0.12), "d"),
	}
	add({
		id = "bolt_bot",
		serial = "SCR-027",
		name = "Bolt Bot",
		era = 1,
		tier = 3,
		class = "Mechanic",
		station = "bench",
		ability = "Speeds up repairs at your workbench.",
		description = "Lanky, earnest and never without a wrench. Has opinions about torque.",
		personality = "wave",
		palette = {
			p = Color3.fromRGB(70, 120, 200),
			s = Color3.fromRGB(230, 234, 240),
			a = Color3.fromRGB(255, 200, 60),
			d = Color3.fromRGB(38, 42, 52),
			m = Color3.fromRGB(140, 146, 156),
			e = Color3.fromRGB(110, 255, 200),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 2.0, 0), {
				leg[1],
				leg[2],
				mirrorX(leg)[1],
				mirrorX(leg)[2],
				block(Vector3.new(1.6, 0.4, 0.8), Vector3.new(0, 2.05, 0), "d"),
			}),
			group("Body", "Base", Vector3.new(0, 2.2, 0), {
				block(Vector3.new(1.8, 2.2, 1.2), Vector3.new(0, 3.35, 0), "p"),
				block(Vector3.new(1.2, 1.0, 0.15), Vector3.new(0, 3.5, -0.62), "s", nil, { name = "ChestPanel" }),
				block(Vector3.new(2.1, 0.35, 1.3), Vector3.new(0, 4.5, 0), "s"),
				cylZ(0.5, 0.5, Vector3.new(0, 2.6, 0.6), "a"),
			}, CFrame.Angles(rad(18), 0, 0)),
			group("Head", "Body", Vector3.new(0, 4.7, 0), {
				cylY(0.4, 0.4, Vector3.new(0, 4.85, 0), "m"),
				block(Vector3.new(1.4, 1.0, 1.1), Vector3.new(0, 5.5, 0), "s"),
				block(Vector3.new(1.2, 0.4, 0.2), Vector3.new(0, 5.55, -0.6), "d", nil, { noRust = true, name = "Visor" }),
				eye(0.3, Vector3.new(-0.3, 5.55, -0.7)),
				eye(0.3, Vector3.new(0.3, 5.55, -0.7)),
				block(Vector3.new(0.2, 0.6, 0.2), Vector3.new(0.5, 6.2, 0), "a"),
			}, CFrame.Angles(rad(35), rad(-10), 0)),
			group("ArmL", "Body", Vector3.new(-1.1, 4.1, 0), {
				block(Vector3.new(0.4, 1.6, 0.4), Vector3.new(-1.2, 3.3, 0), "m"),
				ball(0.55, Vector3.new(-1.2, 2.4, 0), "d"),
			}, CFrame.Angles(0, 0, rad(-10))),
			group("ArmR", "Body", Vector3.new(1.1, 4.1, 0), {
				block(Vector3.new(0.4, 1.6, 0.4), Vector3.new(1.2, 3.3, 0), "m"),
				block(Vector3.new(0.25, 1.0, 0.25), Vector3.new(1.2, 2.1, 0), "m"),
				block(Vector3.new(0.7, 0.3, 0.25), Vector3.new(1.2, 1.55, 0), "a", nil, { name = "Wrench" }),
			}),
		},
		patchCount = 8,
		repairs = {
			repair("limb", "ArmR", Vector3.new(1.2, 3.0, 0), "Reattach the wrench arm"),
			repair("circuit", "Body", Vector3.new(0, 3.5, -0.7), "Fix the chest circuit"),
		},
		core = CFrame.new(0, 3.5, -0.7),
		coreGroup = "Body",
		height = 6.4,
	})
end

-- Scrubber Bot: squat and round with brush hands and a soap tank.
do
	local brushArm = {
		cylX(0.8, 0.4, Vector3.new(-1.55, 2.0, -0.2), "m"),
		cylY(0.5, 0.9, Vector3.new(-2.05, 1.85, -0.3), "a", { name = "Brush" }),
		block(Vector3.new(0.8, 0.25, 0.8), Vector3.new(-2.05, 1.5, -0.3), "s"),
	}
	add({
		id = "scrubber_bot",
		serial = "SCR-033",
		name = "Scrubber Bot",
		era = 1,
		tier = 4,
		class = "Cleaner",
		station = "bench",
		ability = "Scrubs rust off robots on your bench by itself.",
		description = "Hums while it works and polishes anything that stands still for too long.",
		personality = "scrub",
		palette = {
			p = Color3.fromRGB(92, 196, 150),
			s = Color3.fromRGB(240, 240, 236),
			a = Color3.fromRGB(255, 120, 140),
			d = Color3.fromRGB(40, 56, 60),
			m = Color3.fromRGB(150, 160, 164),
			e = Color3.fromRGB(180, 255, 240),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 0.6, 0), {
				block(Vector3.new(2.6, 0.6, 2.2), Vector3.new(0, 0.4, 0), "d"),
				cylX(0.4, 0.7, Vector3.new(-1.1, 0.35, -0.7), "m"),
				cylX(0.4, 0.7, Vector3.new(1.1, 0.35, -0.7), "m"),
				cylX(0.4, 0.7, Vector3.new(-1.1, 0.35, 0.7), "m"),
				cylX(0.4, 0.7, Vector3.new(1.1, 0.35, 0.7), "m"),
			}),
			group("Body", "Base", Vector3.new(0, 0.8, 0), {
				ball(3.0, Vector3.new(0, 2.1, 0), "p"),
				cylY(0.4, 3.05, Vector3.new(0, 1.6, 0), "s"),
				cylY(1.6, 1.1, Vector3.new(0, 2.6, 1.3), "s", { name = "Tank" }),
				cylY(0.3, 0.6, Vector3.new(0, 3.55, 1.3), "a"),
				block(Vector3.new(1.0, 0.6, 0.2), Vector3.new(0, 1.9, -1.45), "a", nil, { name = "Grille" }),
			}, CFrame.Angles(rad(10), 0, rad(14))),
			group("Head", "Body", Vector3.new(0, 3.4, 0), {
				ball(1.5, Vector3.new(0, 3.75, -0.25), "s"),
				block(Vector3.new(1.0, 0.4, 0.3), Vector3.new(0, 3.8, -0.9), "d", nil, { noRust = true }),
				eye(0.32, Vector3.new(-0.25, 3.82, -1.02)),
				eye(0.32, Vector3.new(0.25, 3.82, -1.02)),
			}, CFrame.Angles(rad(25), 0, rad(-12))),
			group("ArmL", "Body", Vector3.new(-1.3, 2.1, -0.2), brushArm, CFrame.Angles(0, 0, rad(-35))),
			group("ArmR", "Body", Vector3.new(1.3, 2.1, -0.2), mirrorX(brushArm)),
		},
		patchCount = 8,
		repairs = {
			repair("cable", "Body", Vector3.new(0.6, 2.8, 1.4), "Reconnect the tank hose"),
			repair("limb", "ArmR", Vector3.new(1.8, 2.0, -0.2), "Reattach the brush arm"),
		},
		core = CFrame.new(0, 2.3, -1.5),
		coreGroup = "Body",
		height = 5.0,
	})
end

-- Clockwork Bot: tall gentleman with a chest gear and a wind-up key.
do
	add({
		id = "clockwork_bot",
		serial = "SCR-041",
		name = "Clockwork Bot",
		era = 1,
		tier = 5,
		class = "Scholar",
		station = "research",
		ability = "Studies blueprints and produces Research Data.",
		description = "Ticks quietly while it thinks. Thinks constantly. Wound by hand every morning, by itself.",
		personality = "tick",
		palette = {
			p = Color3.fromRGB(160, 110, 60),
			s = Color3.fromRGB(226, 190, 110),
			a = Color3.fromRGB(120, 40, 40),
			d = Color3.fromRGB(48, 36, 30),
			m = Color3.fromRGB(200, 170, 110),
			e = Color3.fromRGB(255, 210, 140),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 2.2, 0), {
				block(Vector3.new(0.5, 2.1, 0.5), Vector3.new(-0.55, 1.15, 0), "d"),
				block(Vector3.new(0.5, 2.1, 0.5), Vector3.new(0.55, 1.15, 0), "d"),
				block(Vector3.new(0.75, 0.3, 1.1), Vector3.new(-0.55, 0.15, -0.15), "m"),
				block(Vector3.new(0.75, 0.3, 1.1), Vector3.new(0.55, 0.15, -0.15), "m"),
			}),
			group("Body", "Base", Vector3.new(0, 2.3, 0), {
				block(Vector3.new(2.0, 2.6, 1.4), Vector3.new(0, 3.6, 0), "p"),
				wedge(Vector3.new(2.0, 0.8, 1.4), Vector3.new(0, 2.0, 0), "p", CFrame.Angles(rad(180), 0, 0)),
				cylZ(0.25, 1.4, Vector3.new(0, 3.7, -0.75), "m", { name = "ChestGear" }),
				cylZ(0.3, 0.4, Vector3.new(0, 3.7, -0.85), "a"),
				cylZ(0.9, 0.18, Vector3.new(0, 3.9, 1.1), "m", { name = "KeyShaft" }),
				block(Vector3.new(1.0, 0.6, 0.15), Vector3.new(0, 3.9, 1.6), "s", nil, { name = "Key" }),
			}, CFrame.Angles(rad(22), rad(8), 0)),
			group("Head", "Body", Vector3.new(0, 4.95, 0), {
				cylY(0.9, 1.3, Vector3.new(0, 5.45, 0), "s"),
				cylY(0.2, 1.9, Vector3.new(0, 6.0, 0), "d"),
				cylY(0.9, 1.2, Vector3.new(0, 6.55, 0), "d"),
				eye(0.36, Vector3.new(-0.28, 5.5, -0.62)),
				eye(0.42, Vector3.new(0.3, 5.5, -0.62)),
				block(Vector3.new(0.1, 0.5, 0.1), Vector3.new(0.3, 5.2, -0.66), "m"),
			}, CFrame.Angles(rad(30), 0, rad(18))),
			group("ArmL", "Body", Vector3.new(-1.2, 4.6, 0), {
				block(Vector3.new(0.4, 1.9, 0.4), Vector3.new(-1.25, 3.65, 0), "s"),
				ball(0.5, Vector3.new(-1.25, 2.6, 0), "m"),
			}, CFrame.Angles(0, 0, rad(-12))),
			group("ArmR", "Body", Vector3.new(1.2, 4.6, 0), {
				block(Vector3.new(0.4, 1.9, 0.4), Vector3.new(1.25, 3.65, 0), "s"),
				ball(0.5, Vector3.new(1.25, 2.6, 0), "m"),
			}, CFrame.Angles(0, 0, rad(18))),
		},
		patchCount = 9,
		repairs = {
			repair("gear", "Body", Vector3.new(0, 3.7, -0.85), "Replace the chest gear"),
			repair("screws", "Head", Vector3.new(0, 5.45, -0.7), "Tighten the face plate"),
			repair("weld", "Body", Vector3.new(-0.9, 3.0, -0.4), "Weld the cracked casing"),
		},
		core = CFrame.new(0, 3.0, -0.75),
		coreGroup = "Body",
		height = 7.0,
	})
end

-- Mini Loader: a forklift with a face and a can-do attitude.
do
	add({
		id = "mini_loader",
		serial = "SCR-052",
		name = "Mini Loader",
		era = 1,
		tier = 6,
		class = "Hauler",
		station = "line",
		ability = "Hauls salvage along the restoration line.",
		description = "Small, stubborn and stronger than it looks. Lifts things just to show you it can.",
		personality = "lift",
		palette = {
			p = Color3.fromRGB(240, 180, 40),
			s = Color3.fromRGB(56, 60, 70),
			a = Color3.fromRGB(230, 70, 60),
			d = Color3.fromRGB(32, 34, 40),
			m = Color3.fromRGB(150, 154, 160),
			e = Color3.fromRGB(150, 230, 255),
		},
		groups = {
			group("Base", nil, Vector3.new(0, 0.7, 0), {
				block(Vector3.new(0.7, 1.0, 3.0), Vector3.new(-1.2, 0.5, 0.2), "d", nil, { name = "TreadL" }),
				block(Vector3.new(0.7, 1.0, 3.0), Vector3.new(1.2, 0.5, 0.2), "d", nil, { name = "TreadR" }),
				cylX(0.75, 0.9, Vector3.new(-1.2, 0.5, -1.25), "m"),
				cylX(0.75, 0.9, Vector3.new(1.2, 0.5, -1.25), "m"),
				cylX(0.75, 0.9, Vector3.new(-1.2, 0.5, 1.65), "m"),
				cylX(0.75, 0.9, Vector3.new(1.2, 0.5, 1.65), "m"),
				block(Vector3.new(1.8, 0.5, 2.6), Vector3.new(0, 0.85, 0.2), "s"),
			}),
			group("Body", "Base", Vector3.new(0, 1.1, 0.4), {
				block(Vector3.new(2.6, 1.6, 2.4), Vector3.new(0, 1.9, 0.6), "p"),
				block(Vector3.new(2.7, 0.3, 2.5), Vector3.new(0, 2.75, 0.6), "s"),
				block(Vector3.new(1.0, 0.8, 0.8), Vector3.new(0, 2.0, 2.0), "s", nil, { name = "Counterweight" }),
				block(Vector3.new(0.3, 3.0, 0.3), Vector3.new(-0.9, 3.1, -0.6), "m", nil, { name = "MastL" }),
				block(Vector3.new(0.3, 3.0, 0.3), Vector3.new(0.9, 3.1, -0.6), "m", nil, { name = "MastR" }),
			}, CFrame.Angles(rad(-8), 0, rad(9))),
			group("Head", "Body", Vector3.new(0, 2.9, 0.8), {
				block(Vector3.new(1.8, 1.2, 1.4), Vector3.new(0, 3.5, 0.9), "p"),
				block(Vector3.new(1.5, 0.6, 0.1), Vector3.new(0, 3.55, 0.17), "d", nil, { noRust = true, name = "Windscreen" }),
				eye(0.42, Vector3.new(-0.4, 3.55, 0.1)),
				eye(0.42, Vector3.new(0.4, 3.55, 0.1)),
				ball(0.35, Vector3.new(0, 4.2, 0.9), "a", { name = "Beacon" }),
			}, CFrame.Angles(rad(24), 0, 0)),
			group("Extra", "Body", Vector3.new(0, 1.6, -0.9), {
				block(Vector3.new(1.9, 0.35, 0.3), Vector3.new(0, 1.7, -0.85), "m"),
				block(Vector3.new(0.3, 0.15, 1.8), Vector3.new(-0.6, 1.4, -1.8), "m", nil, { name = "ForkL" }),
				block(Vector3.new(0.3, 0.15, 1.8), Vector3.new(0.6, 1.4, -1.8), "m", nil, { name = "ForkR" }),
			}, CFrame.new(0, -0.6, 0) * CFrame.Angles(rad(-14), 0, 0)),
		},
		patchCount = 10,
		repairs = {
			repair("cable", "Body", Vector3.new(0.9, 2.6, -0.6), "Reconnect the lift hydraulics"),
			repair("gear", "Base", Vector3.new(-1.2, 0.5, -1.25), "Replace the drive sprocket"),
			repair("weld", "Extra", Vector3.new(0, 1.7, -0.9), "Weld the fork carriage"),
		},
		core = CFrame.new(0, 1.9, -0.65),
		coreGroup = "Body",
		height = 5.2,
	})
end

--[[ ERA 2: INDUSTRIAL REVOLUTION ]]

local INDUSTRIAL = {
	p = Color3.fromRGB(240, 190, 40),
	s = Color3.fromRGB(60, 62, 70),
	a = Color3.fromRGB(230, 90, 40),
	d = Color3.fromRGB(30, 32, 36),
	m = Color3.fromRGB(170, 174, 180),
	e = Color3.fromRGB(255, 240, 160),
}

local function paletteWith(over: { [string]: Color3 }): { [string]: Color3 }
	local p = table.clone(INDUSTRIAL)
	for k, v in over do
		p[k] = v
	end
	return p
end

-- Hydraulic Bot: piston legs and a heavy chest that unfolds on reboot.
do
	local piston = {
		cylY(1.6, 0.7, Vector3.new(-0.8, 1.2, 0), "s"),
		cylY(1.4, 0.4, Vector3.new(-0.8, 2.6, 0), "m", { name = "Piston" }),
		block(Vector3.new(1.0, 0.4, 1.4), Vector3.new(-0.8, 0.2, -0.1), "d"),
	}
	add({
		id = "hydraulic_bot",
		serial = "IND-101",
		name = "Hydraulic Bot",
		era = 2,
		tier = 7,
		class = "Heavy Lifter",
		station = "line",
		ability = "Drives the restoration line with hydraulic muscle.",
		description = "Every movement comes with a hiss. It insists the hiss is part of its charm.",
		personality = "hiss",
		palette = INDUSTRIAL,
		groups = {
			group("Base", nil, Vector3.new(0, 3.2, 0), {
				piston[1],
				piston[2],
				piston[3],
				mirrorX(piston)[1],
				mirrorX(piston)[2],
				mirrorX(piston)[3],
				block(Vector3.new(2.4, 0.5, 1.2), Vector3.new(0, 3.3, 0), "d"),
			}),
			group("Body", "Base", Vector3.new(0, 3.5, 0), {
				block(Vector3.new(3.0, 2.4, 1.8), Vector3.new(0, 4.8, 0), "p"),
				block(Vector3.new(3.2, 0.5, 2.0), Vector3.new(0, 6.1, 0), "s"),
				block(Vector3.new(1.8, 1.2, 0.2), Vector3.new(0, 4.8, -0.95), "s", nil, { name = "ChestDoor" }),
				cylY(1.4, 0.5, Vector3.new(-1.0, 5.0, 1.0), "m"),
				cylY(1.4, 0.5, Vector3.new(1.0, 5.0, 1.0), "m"),
			}, CFrame.Angles(rad(15), 0, rad(-8))),
			group("Head", "Body", Vector3.new(0, 6.3, 0), {
				block(Vector3.new(1.6, 1.0, 1.3), Vector3.new(0, 6.9, -0.1), "s"),
				block(Vector3.new(1.4, 0.35, 0.2), Vector3.new(0, 6.95, -0.8), "d", nil, { noRust = true }),
				eye(0.3, Vector3.new(-0.35, 6.95, -0.9)),
				eye(0.3, Vector3.new(0.35, 6.95, -0.9)),
			}, CFrame.Angles(rad(30), 0, 0)),
			group("ArmL", "Body", Vector3.new(-1.7, 5.6, 0), {
				cylY(1.8, 0.6, Vector3.new(-1.9, 4.6, 0), "m"),
				block(Vector3.new(0.9, 0.9, 0.9), Vector3.new(-1.9, 3.5, 0), "p"),
			}, CFrame.Angles(0, 0, rad(-20))),
			group("ArmR", "Body", Vector3.new(1.7, 5.6, 0), {
				cylY(1.8, 0.6, Vector3.new(1.9, 4.6, 0), "m"),
				block(Vector3.new(0.9, 0.9, 0.9), Vector3.new(1.9, 3.5, 0), "p"),
			}, CFrame.Angles(0, 0, rad(25))),
		},
		patchCount = 10,
		repairs = {
			repair("cable", "Base", Vector3.new(0.8, 2.4, -0.3), "Reconnect the hydraulic line"),
			repair("screws", "Body", Vector3.new(0, 4.8, -1.0), "Bolt the chest door"),
			repair("weld", "ArmR", Vector3.new(1.9, 4.6, -0.3), "Weld the arm cylinder"),
		},
		core = CFrame.new(0, 4.8, -1.0),
		coreGroup = "Body",
		height = 7.6,
	})
end

-- Welding Bot: a torch arm and a flip-down welding mask.
do
	add({
		id = "welding_bot",
		serial = "IND-118",
		name = "Welding Bot",
		era = 2,
		tier = 8,
		class = "Welder",
		station = "bench",
		ability = "Welds damaged panels at your workbench.",
		description = "Flips its mask down before every job, including jobs that do not involve welding.",
		personality = "weld",
		palette = paletteWith({ p = Color3.fromRGB(70, 90, 110), a = Color3.fromRGB(255, 140, 40) }),
		groups = {
			group("Base", nil, Vector3.new(0, 1.2, 0), {
				cylY(1.2, 2.6, Vector3.new(0, 0.6, 0), "d"),
				cylY(0.3, 2.8, Vector3.new(0, 1.3, 0), "p"),
			}),
			group("Body", "Base", Vector3.new(0, 1.4, 0), {
				block(Vector3.new(2.4, 2.4, 1.8), Vector3.new(0, 2.7, 0), "p"),
				cylY(1.8, 1.0, Vector3.new(0, 2.8, 1.2), "a", { name = "GasTank" }),
				block(Vector3.new(1.2, 0.8, 0.2), Vector3.new(0, 2.6, -0.95), "s"),
			}, CFrame.Angles(rad(12), rad(10), 0)),
			group("Head", "Body", Vector3.new(0, 3.9, 0), {
				block(Vector3.new(1.4, 1.1, 1.2), Vector3.new(0, 4.5, 0), "s"),
				block(Vector3.new(1.5, 1.2, 0.2), Vector3.new(0, 4.5, -0.7), "d", nil, { name = "Mask", noRust = true }),
				eye(0.32, Vector3.new(-0.3, 4.55, -0.82)),
				eye(0.32, Vector3.new(0.3, 4.55, -0.82)),
			}, CFrame.Angles(rad(28), 0, rad(-10))),
			group("ArmL", "Body", Vector3.new(-1.4, 3.4, 0), {
				block(Vector3.new(0.5, 1.8, 0.5), Vector3.new(-1.5, 2.5, 0), "m"),
				block(Vector3.new(0.7, 0.6, 0.7), Vector3.new(-1.5, 1.4, 0), "s"),
			}),
			group("ArmR", "Body", Vector3.new(1.4, 3.4, 0), {
				block(Vector3.new(0.5, 1.6, 0.5), Vector3.new(1.5, 2.6, 0), "m"),
				cylY(1.0, 0.3, Vector3.new(1.5, 1.4, -0.2), "a", { name = "Torch" }),
				ball(0.25, Vector3.new(1.5, 0.85, -0.2), "g", { noRust = true, name = "TorchTip" }),
			}, CFrame.Angles(0, 0, rad(30))),
		},
		patchCount = 11,
		repairs = {
			repair("weld", "Body", Vector3.new(0.9, 2.2, -0.8), "Weld the side panel"),
			repair("cable", "Body", Vector3.new(0, 3.5, 1.3), "Reconnect the gas line"),
			repair("limb", "ArmR", Vector3.new(1.5, 2.4, 0), "Attach the torch arm"),
		},
		core = CFrame.new(0, 2.6, -1.0),
		coreGroup = "Body",
		height = 5.6,
	})
end

-- Magnet Bot: a horseshoe magnet head and clamp hands.
do
	add({
		id = "magnet_bot",
		serial = "IND-125",
		name = "Magnet Bot",
		era = 2,
		tier = 9,
		class = "Sorter",
		station = "sorter",
		ability = "Pulls useful metal out of scrap: lots of Components.",
		description = "Keys, coins and spoons follow it around. It pretends not to notice.",
		personality = "pulse",
		palette = paletteWith({ p = Color3.fromRGB(200, 50, 50), s = Color3.fromRGB(220, 224, 230) }),
		groups = {
			group("Base", nil, Vector3.new(0, 1.0, 0), {
				block(Vector3.new(2.8, 0.8, 2.0), Vector3.new(0, 0.4, 0), "d"),
				cylX(2.9, 0.6, Vector3.new(0, 0.35, -0.7), "m"),
				cylX(2.9, 0.6, Vector3.new(0, 0.35, 0.7), "m"),
			}),
			group("Body", "Base", Vector3.new(0, 1.0, 0), {
				cylY(2.6, 2.2, Vector3.new(0, 2.3, 0), "s"),
				cylY(0.4, 2.3, Vector3.new(0, 2.3, 0), "p"),
				block(Vector3.new(1.0, 0.7, 0.2), Vector3.new(0, 2.8, -1.1), "a"),
			}, CFrame.Angles(rad(14), 0, rad(8))),
			group("Head", "Body", Vector3.new(0, 3.6, 0), {
				block(Vector3.new(0.7, 1.8, 0.8), Vector3.new(-0.9, 4.5, 0), "p"),
				block(Vector3.new(0.7, 1.8, 0.8), Vector3.new(0.9, 4.5, 0), "p"),
				block(Vector3.new(2.5, 0.7, 0.8), Vector3.new(0, 3.85, 0), "p"),
				block(Vector3.new(0.75, 0.4, 0.85), Vector3.new(-0.9, 5.45, 0), "s", { noRust = true }),
				block(Vector3.new(0.75, 0.4, 0.85), Vector3.new(0.9, 5.45, 0), "s", { noRust = true }),
				eye(0.36, Vector3.new(-0.3, 3.9, -0.45)),
				eye(0.36, Vector3.new(0.3, 3.9, -0.45)),
			}, CFrame.Angles(rad(35), 0, 0)),
			group("ArmL", "Body", Vector3.new(-1.2, 3.0, 0), {
				cylX(1.0, 0.45, Vector3.new(-1.7, 3.0, 0), "m"),
				block(Vector3.new(0.4, 0.9, 0.9), Vector3.new(-2.35, 3.0, 0), "p", nil, { name = "Clamp" }),
			}, CFrame.Angles(0, 0, rad(-40))),
			group("ArmR", "Body", Vector3.new(1.2, 3.0, 0), {
				cylX(1.0, 0.45, Vector3.new(1.7, 3.0, 0), "m"),
				block(Vector3.new(0.4, 0.9, 0.9), Vector3.new(2.35, 3.0, 0), "p", nil, { name = "Clamp" }),
			}),
		},
		patchCount = 11,
		repairs = {
			repair("circuit", "Body", Vector3.new(0, 2.8, -1.2), "Fix the field controller"),
			repair("gear", "Base", Vector3.new(1.4, 0.35, -0.7), "Replace the track gear"),
			repair("screws", "Head", Vector3.new(0, 3.85, -0.45), "Tighten the magnet yoke"),
		},
		core = CFrame.new(0, 2.0, -1.15),
		coreGroup = "Body",
		height = 6.0,
	})
end

-- Cargo Titan: a huge hauler with a container on its back.
do
	add({
		id = "cargo_titan",
		serial = "IND-140",
		name = "Cargo Titan",
		era = 2,
		tier = 10,
		class = "Transporter",
		station = "line",
		ability = "Moves whole batches along the line at once.",
		description = "Gentle, enormous and very careful where it puts its feet.",
		personality = "stomp",
		palette = paletteWith({ p = Color3.fromRGB(60, 120, 170), a = Color3.fromRGB(240, 190, 40) }),
		groups = {
			group("Base", nil, Vector3.new(0, 2.4, 0), {
				block(Vector3.new(1.1, 2.4, 1.3), Vector3.new(-1.0, 1.3, 0), "s"),
				block(Vector3.new(1.1, 2.4, 1.3), Vector3.new(1.0, 1.3, 0), "s"),
				block(Vector3.new(1.4, 0.5, 1.9), Vector3.new(-1.0, 0.25, -0.2), "d"),
				block(Vector3.new(1.4, 0.5, 1.9), Vector3.new(1.0, 0.25, -0.2), "d"),
			}),
			group("Body", "Base", Vector3.new(0, 2.6, 0), {
				block(Vector3.new(3.4, 2.8, 2.2), Vector3.new(0, 4.0, 0), "p"),
				block(Vector3.new(3.0, 2.0, 2.6), Vector3.new(0, 5.2, 2.2), "a", nil, { name = "Container" }),
				block(Vector3.new(2.0, 1.0, 0.2), Vector3.new(0, 4.0, -1.15), "s"),
			}, CFrame.Angles(rad(14), 0, rad(-6))),
			group("Head", "Body", Vector3.new(0, 5.5, -0.3), {
				block(Vector3.new(1.6, 1.1, 1.3), Vector3.new(0, 6.0, -0.5), "s"),
				eye(0.34, Vector3.new(-0.35, 6.05, -1.2)),
				eye(0.34, Vector3.new(0.35, 6.05, -1.2)),
				block(Vector3.new(1.3, 0.25, 0.15), Vector3.new(0, 6.45, -1.18), "a", { noRust = true }),
			}, CFrame.Angles(rad(30), 0, 0)),
			group("ArmL", "Body", Vector3.new(-1.9, 5.0, 0), {
				block(Vector3.new(0.8, 2.6, 0.8), Vector3.new(-2.1, 3.7, 0), "p"),
				block(Vector3.new(1.0, 0.8, 1.0), Vector3.new(-2.1, 2.2, 0), "d"),
			}, CFrame.Angles(0, 0, rad(-15))),
			group("ArmR", "Body", Vector3.new(1.9, 5.0, 0), {
				block(Vector3.new(0.8, 2.6, 0.8), Vector3.new(2.1, 3.7, 0), "p"),
				block(Vector3.new(1.0, 0.8, 1.0), Vector3.new(2.1, 2.2, 0), "d"),
			}, CFrame.Angles(0, 0, rad(15))),
		},
		patchCount = 12,
		repairs = {
			repair("weld", "Body", Vector3.new(1.2, 4.5, -1.1), "Weld the hull plate"),
			repair("screws", "Body", Vector3.new(0, 4.0, -1.25), "Bolt the cargo latch"),
			repair("gear", "Base", Vector3.new(-1.0, 1.6, -0.7), "Replace the knee gear"),
		},
		core = CFrame.new(0, 4.0, -1.2),
		coreGroup = "Body",
		height = 7.4,
	})
end

-- Industrial Fabricator: a walking workshop with a chimney and press arm.
do
	add({
		id = "industrial_fabricator",
		serial = "IND-160",
		name = "Industrial Fabricator",
		era = 2,
		tier = 11,
		class = "Fabricator",
		station = "sorter",
		ability = "Manufactures Components from raw scrap.",
		description = "A factory that learned to walk. Smells faintly of hot oil and accomplishment.",
		personality = "press",
		palette = paletteWith({ p = Color3.fromRGB(110, 120, 130), a = Color3.fromRGB(240, 190, 40) }),
		groups = {
			group("Base", nil, Vector3.new(0, 1.4, 0), {
				block(Vector3.new(3.6, 1.0, 2.8), Vector3.new(0, 0.5, 0), "d"),
				cylX(3.7, 0.8, Vector3.new(0, 0.4, -1.0), "m"),
				cylX(3.7, 0.8, Vector3.new(0, 0.4, 1.0), "m"),
			}),
			group("Body", "Base", Vector3.new(0, 1.3, 0), {
				block(Vector3.new(3.4, 3.0, 2.6), Vector3.new(0, 2.8, 0), "p"),
				cylY(2.4, 0.8, Vector3.new(1.1, 5.2, 0.7), "s", { name = "Chimney" }),
				block(Vector3.new(2.0, 1.2, 0.2), Vector3.new(0, 2.4, -1.35), "a", nil, { name = "Hatch" }),
				block(Vector3.new(3.6, 0.4, 2.8), Vector3.new(0, 4.35, 0), "a"),
			}, CFrame.Angles(rad(10), 0, rad(10))),
			group("Head", "Body", Vector3.new(-0.6, 4.6, -0.4), {
				block(Vector3.new(1.4, 1.0, 1.2), Vector3.new(-0.6, 5.1, -0.4), "s"),
				eye(0.32, Vector3.new(-0.9, 5.15, -1.05)),
				eye(0.32, Vector3.new(-0.3, 5.15, -1.05)),
			}, CFrame.Angles(rad(30), 0, 0)),
			group("ArmL", "Body", Vector3.new(-1.9, 3.6, 0), {
				block(Vector3.new(0.7, 2.0, 0.7), Vector3.new(-2.1, 2.6, -0.2), "m"),
				block(Vector3.new(1.2, 0.5, 1.2), Vector3.new(-2.1, 1.5, -0.2), "a", nil, { name = "Press" }),
			}, CFrame.Angles(0, 0, rad(-25))),
			group("ArmR", "Body", Vector3.new(1.9, 3.6, 0), {
				block(Vector3.new(0.7, 2.0, 0.7), Vector3.new(2.1, 2.6, -0.2), "m"),
				cylY(0.6, 0.9, Vector3.new(2.1, 1.4, -0.2), "a", { name = "Drill" }),
			}),
		},
		patchCount = 12,
		repairs = {
			repair("circuit", "Body", Vector3.new(0, 2.4, -1.45), "Fix the control board"),
			repair("cable", "Body", Vector3.new(1.1, 4.3, 0.7), "Reconnect the furnace feed"),
			repair("limb", "ArmL", Vector3.new(-2.1, 2.4, -0.2), "Attach the press arm"),
		},
		core = CFrame.new(0, 3.2, -1.35),
		coreGroup = "Body",
		height = 6.6,
	})
end

table.sort(defs, function(a, b)
	return a.tier < b.tier
end)

local byId: { [string]: RobotDef } = {}
for _, d in defs do
	byId[d.id] = d
end

local STATION_NAMES = {
	bench = "Workbench Helper",
	sorter = "Parts Sorter",
	research = "Research Desk",
	line = "Restoration Line",
}

local function ofEra(era: number): { RobotDef }
	local out = {}
	for _, d in defs do
		if d.era == era then
			table.insert(out, d)
		end
	end
	return out
end

return {
	List = defs,
	ById = byId,
	StationNames = STATION_NAMES,
	Stations = { "bench", "sorter", "research", "line" },
	ofEra = ofEra,
}
