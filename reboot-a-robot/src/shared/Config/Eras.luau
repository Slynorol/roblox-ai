--!strict
--[[
	Technology eras. Each era adds at least one new capability, not just bigger
	numbers. Eras 3-5 are designed but not implemented: they have no robots yet
	and stay locked until their content exists.
]]

export type Era = {
	id: number,
	name: string,
	tagline: string,
	capability: string, -- the new mechanic this era introduces
	unlockResearch: string?, -- research that opens the era
	implemented: boolean,
	palette: { floor: Color3, trim: Color3, accent: Color3, light: Color3 },
}

local Eras: { Era } = {
	{
		id = 1,
		name = "Scrapyard Technology",
		tagline = "Rusty metal, warm lamps and a lot of elbow grease.",
		capability = "Hand restoration, assistants, sorting, research and the first restoration line.",
		unlockResearch = nil,
		implemented = true,
		palette = {
			floor = Color3.fromRGB(118, 112, 104),
			trim = Color3.fromRGB(140, 92, 58),
			accent = Color3.fromRGB(255, 176, 76),
			light = Color3.fromRGB(255, 214, 160),
		},
	},
	{
		id = 2,
		name = "Industrial Revolution",
		tagline = "Yellow machinery, hydraulics and cranes.",
		capability = "Pressure washer area cleaning, welding station precision assist and the automated sorter that sells for you.",
		unlockResearch = "industrial_licence",
		implemented = true,
		palette = {
			floor = Color3.fromRGB(96, 98, 102),
			trim = Color3.fromRGB(236, 184, 36),
			accent = Color3.fromRGB(255, 206, 60),
			light = Color3.fromRGB(255, 236, 200),
		},
	},
	{
		id = 3,
		name = "Cybernetic Technology",
		tagline = "White alloy, blue light and drones.",
		capability = "Diagnostic scanner reveals hidden damage; drones carry salvage between stations.",
		unlockResearch = "cyber_licence",
		implemented = false,
		palette = {
			floor = Color3.fromRGB(220, 226, 234),
			trim = Color3.fromRGB(80, 160, 255),
			accent = Color3.fromRGB(110, 200, 255),
			light = Color3.fromRGB(210, 235, 255),
		},
	},
	{
		id = 4,
		name = "Quantum Technology",
		tagline = "Purple energy and floating machinery.",
		capability = "Phase cleaning works on several robots at once; gravity conveyors.",
		unlockResearch = "quantum_licence",
		implemented = false,
		palette = {
			floor = Color3.fromRGB(46, 36, 70),
			trim = Color3.fromRGB(170, 100, 255),
			accent = Color3.fromRGB(200, 140, 255),
			light = Color3.fromRGB(220, 200, 255),
		},
	},
	{
		id = 5,
		name = "Celestial Technology",
		tagline = "Gold alloys and cosmic energy.",
		capability = "Star forge assembles new robots from collected blueprints.",
		unlockResearch = "celestial_licence",
		implemented = false,
		palette = {
			floor = Color3.fromRGB(40, 36, 30),
			trim = Color3.fromRGB(230, 190, 90),
			accent = Color3.fromRGB(255, 220, 120),
			light = Color3.fromRGB(255, 244, 210),
		},
	},
}

return Eras
