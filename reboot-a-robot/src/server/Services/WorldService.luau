--!strict
--[[
	WorldService
	Builds the map from primitives at server start: the central plaza with the
	co-op Colossus pad, the research facility, the robot showcase and eight
	workshop plots. Everything is anchored; decorative parts have collisions,
	queries and shadows switched off where they do not matter.

	Tags and attributes the client reads for local animation:
	  ConveyorRoller, Fan, Blinker, ChuteFlap  (CollectionService tags)
	  Gate = "<research id>"   on station folders that unlock with research
	  Panel = "<panel name>"   on ProximityPrompts that open a UI panel
]]

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlotLayout = require(Shared.Config.PlotLayout)
local Eras = require(Shared.Config.Eras)

local WorldService = {}

local ERA1 = Eras[1].palette
local ERA2 = Eras[2].palette

local C = {
	concrete = Color3.fromRGB(122, 118, 112),
	concreteDark = Color3.fromRGB(92, 90, 88),
	wall = Color3.fromRGB(70, 78, 92),
	wallLight = Color3.fromRGB(96, 104, 118),
	steel = Color3.fromRGB(132, 138, 148),
	darkSteel = Color3.fromRGB(52, 56, 64),
	rust = Color3.fromRGB(150, 86, 48),
	copper = Color3.fromRGB(184, 110, 64),
	wood = Color3.fromRGB(150, 108, 70),
	woodDark = Color3.fromRGB(104, 74, 50),
	hazard = Color3.fromRGB(240, 186, 40),
	black = Color3.fromRGB(30, 32, 36),
	teal = Color3.fromRGB(40, 150, 160),
	screen = Color3.fromRGB(18, 40, 54),
	cyan = Color3.fromRGB(64, 214, 236),
	amber = Color3.fromRGB(255, 186, 74),
	red = Color3.fromRGB(210, 70, 60),
	green = Color3.fromRGB(90, 200, 120),
	cork = Color3.fromRGB(176, 136, 92),
	paper = Color3.fromRGB(236, 230, 214),
}

-- Primitive helpers --------------------------------------------------------------------

type PartProps = {
	size: Vector3,
	cf: CFrame,
	color: Color3?,
	material: Enum.Material?,
	shape: Enum.PartType?,
	parent: Instance,
	name: string?,
	collide: boolean?,
	shadow: boolean?,
	transparency: number?,
	reflectance: number?,
	wedge: boolean?,
}

local function part(p: PartProps): BasePart
	local inst: BasePart
	if p.wedge then
		inst = Instance.new("WedgePart")
	else
		local pt = Instance.new("Part")
		pt.Shape = p.shape or Enum.PartType.Block
		inst = pt
	end
	inst.Anchored = true
	inst.Size = p.size
	inst.CFrame = p.cf
	inst.Color = p.color or C.steel
	inst.Material = p.material or Enum.Material.SmoothPlastic
	inst.TopSurface = Enum.SurfaceType.Smooth
	inst.BottomSurface = Enum.SurfaceType.Smooth
	inst.Transparency = p.transparency or 0
	inst.Reflectance = p.reflectance or 0
	inst.CanCollide = p.collide ~= false
	if p.collide == false then
		inst.CanQuery = false
		inst.CanTouch = false
	end
	inst.CastShadow = p.shadow ~= false
	inst.Name = p.name or "Part"
	inst.Parent = p.parent
	return inst
end

-- Decoration: no collision, no queries, optionally no shadow.
local function deco(p: PartProps): BasePart
	p.collide = false
	return part(p)
end

-- A cylinder whose axis runs from a to b.
local function pipe(a: Vector3, b: Vector3, radius: number, color: Color3, parent: Instance, material: Enum.Material?): BasePart
	local len = (b - a).Magnitude
	local cf = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.rad(90), 0)
	return deco({
		size = Vector3.new(len, radius * 2, radius * 2),
		cf = cf,
		color = color,
		material = material or Enum.Material.Metal,
		shape = Enum.PartType.Cylinder,
		parent = parent,
		name = "Pipe",
		shadow = false,
	})
end

local function folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number, shadows: boolean?)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = shadows == true
	l.Parent = parent
end

-- Text on a part face. Signs stay small and in the world; no floating text.
local function sign(p: BasePart, face: Enum.NormalId, text: string, color: Color3?, bg: Color3?, name: string?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.4
	gui.Parent = p
	local label = Instance.new("TextLabel")
	label.Name = name or "Text"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = bg or C.black
	label.BackgroundTransparency = if bg then 0 else 1
	label.Text = text
	label.TextColor3 = color or C.paper
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.PaddingTop = UDim.new(0.12, 0)
	pad.PaddingBottom = UDim.new(0.12, 0)
	pad.Parent = label
	return label
end

local function prompt(at: BasePart, action: string, object: string, panel: string)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object
	pp.MaxActivationDistance = 11
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp.GamepadKeyCode = Enum.KeyCode.ButtonY
	pp:SetAttribute("Panel", panel)
	pp.Parent = at
end

local function bolts(cf: CFrame, w: number, h: number, parent: Instance)
	for _, o in { Vector3.new(-w / 2, h / 2, 0), Vector3.new(w / 2, h / 2, 0), Vector3.new(-w / 2, -h / 2, 0), Vector3.new(w / 2, -h / 2, 0) } do
		deco({ size = Vector3.new(0.35, 0.35, 0.35), cf = cf * CFrame.new(o), color = C.darkSteel, material = Enum.Material.Metal, shape = Enum.PartType.Ball, parent = parent, shadow = false })
	end
end

-- Lighting ------------------------------------------------------------------------------

local function setupLighting()
	Lighting.Ambient = Color3.fromRGB(70, 72, 84)
	Lighting.OutdoorAmbient = Color3.fromRGB(120, 118, 128)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ExposureCompensation = 0.1
	local atmo = Instance.new("Atmosphere")
	atmo.Density = 0.28
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(214, 198, 180)
	atmo.Decay = Color3.fromRGB(110, 120, 140)
	atmo.Glare = 0.1
	atmo.Haze = 1.2
	atmo.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Brightness = 0.02
	cc.Contrast = 0.08
	cc.Saturation = 0.06
	cc.TintColor = Color3.fromRGB(255, 248, 238)
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.35
	bloom.Size = 18
	bloom.Threshold = 1.6 -- only genuinely bright things glow
	bloom.Parent = Lighting
	local sun = Instance.new("SunRaysEffect")
	sun.Intensity = 0.03
	sun.Spread = 0.6
	sun.Parent = Lighting
end

-- Plaza ----------------------------------------------------------------------------------

local function buildPlaza(world: Folder)
	local plaza = folder("Plaza", world)
	-- ground: a big concrete apron that also carries the paths to every plot
	part({ size = Vector3.new(330, 2, 330), cf = CFrame.new(0, -1.02, 0), color = C.concreteDark, material = Enum.Material.Concrete, parent = plaza, name = "Ground" })
	deco({ size = Vector3.new(2, 96, 96), cf = CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.concrete, material = Enum.Material.Concrete, shape = Enum.PartType.Cylinder, parent = plaza, shadow = false })
	deco({ size = Vector3.new(2.1, 60, 60), cf = CFrame.new(0, 0.04, 0) * CFrame.Angles(0, 0, math.rad(90)), color = Color3.fromRGB(104, 100, 96), material = Enum.Material.Slate, shape = Enum.PartType.Cylinder, parent = plaza, shadow = false })
	-- painted ring
	for i = 0, 31 do
		local a = i / 32 * math.pi * 2
		local stripe = (i % 2 == 0)
		deco({
			size = Vector3.new(0.06, 0.1, 8),
			cf = CFrame.new(math.cos(a) * 46, 0.08, math.sin(a) * 46) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, math.rad(90)),
			color = if stripe then C.hazard else C.black,
			parent = plaza,
			shadow = false,
		})
	end
	-- paths to plots
	for i = 1, PlotLayout.Count do
		local plotCf = PlotLayout.plotCFrame(i)
		local dir = -plotCf.Position.Unit
		local from = dir * -48
		local to = plotCf.Position + dir * 30
		local mid = (from + to) / 2
		local len = (to - from).Magnitude
		deco({ size = Vector3.new(14, 0.1, len), cf = CFrame.lookAt(mid, to) + Vector3.new(0, 0.03, 0), color = Color3.fromRGB(84, 84, 88), material = Enum.Material.Asphalt, parent = plaza, shadow = false })
		for s = 0, math.floor(len / 8) - 1 do
			deco({
				size = Vector3.new(0.5, 0.12, 3),
				cf = CFrame.lookAt(from, to) * CFrame.new(0, 0.05, -(s * 8 + 4)),
				color = C.paper,
				parent = plaza,
				shadow = false,
			})
		end
	end

	-- Colossus pad (the shared co-op build); the robot itself is drawn by clients
	local pad = part({ size = Vector3.new(3, 34, 34), cf = CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.darkSteel, material = Enum.Material.DiamondPlate, shape = Enum.PartType.Cylinder, parent = plaza, name = "ColossusPad" })
	local _ = pad
	deco({ size = Vector3.new(0.4, 35, 35), cf = CFrame.new(0, 3.05, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.hazard, material = Enum.Material.SmoothPlastic, shape = Enum.PartType.Cylinder, parent = plaza, shadow = false, transparency = 0 })
	deco({ size = Vector3.new(0.5, 31, 31), cf = CFrame.new(0, 3.1, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.darkSteel, material = Enum.Material.DiamondPlate, shape = Enum.PartType.Cylinder, parent = plaza, shadow = false })
	-- scaffold towers
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		local base = Vector3.new(math.cos(a) * 19, 0, math.sin(a) * 19)
		for h = 0, 3 do
			deco({ size = Vector3.new(0.5, 6, 0.5), cf = CFrame.new(base + Vector3.new(1.5, 3 + h * 6, 1.5)), color = C.hazard, material = Enum.Material.Metal, parent = plaza })
			deco({ size = Vector3.new(0.5, 6, 0.5), cf = CFrame.new(base + Vector3.new(-1.5, 3 + h * 6, -1.5)), color = C.hazard, material = Enum.Material.Metal, parent = plaza })
			deco({ size = Vector3.new(3.6, 0.4, 3.6), cf = CFrame.new(base + Vector3.new(0, 6 + h * 6, 0)), color = C.darkSteel, material = Enum.Material.DiamondPlate, parent = plaza })
		end
		local lamp = deco({ size = Vector3.new(1.2, 1.2, 1.2), cf = CFrame.new(base + Vector3.new(0, 25, 0)), color = C.amber, material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = plaza, shadow = false })
		light(lamp, ERA1.light, 40, 1.4)
	end
	-- co-op terminal
	local term = part({ size = Vector3.new(4, 5, 1.4), cf = CFrame.new(0, 5.5, -19) , color = C.wall, material = Enum.Material.Metal, parent = plaza, name = "CoopTerminal" })
	local screen = deco({ size = Vector3.new(3.4, 2.4, 0.1), cf = term.CFrame * CFrame.new(0, 0.8, -0.72), color = C.screen, material = Enum.Material.Neon, parent = plaza, shadow = false })
	sign(screen, Enum.NormalId.Front, "COLOSSUS PROJECT", C.cyan)
	prompt(term, "Contribute", "Colossus Project", "Coop")
	part({ size = Vector3.new(6, 3, 6), cf = CFrame.new(0, 1.5, -19), color = C.darkSteel, material = Enum.Material.DiamondPlate, parent = plaza })

	-- spawn for new characters (PlotService moves owners to their workshop)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlazaSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.CFrame = CFrame.new(0, 3.6, -30)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = plaza

	-- lamp posts around the plaza
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		local p = Vector3.new(math.cos(a) * 54, 0, math.sin(a) * 54)
		part({ size = Vector3.new(0.8, 14, 0.8), cf = CFrame.new(p + Vector3.new(0, 7, 0)), color = C.darkSteel, material = Enum.Material.Metal, parent = plaza, name = "LampPost" })
		deco({ size = Vector3.new(3, 0.5, 1), cf = CFrame.new(p + Vector3.new(0, 14, 0)) * CFrame.Angles(0, -a, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = plaza })
		local bulb = deco({ size = Vector3.new(1.2, 0.6, 1.2), cf = CFrame.new(p + Vector3.new(0, 13.6, 0)), color = Color3.fromRGB(255, 230, 190), material = Enum.Material.Neon, parent = plaza, shadow = false })
		light(bulb, ERA1.light, 26, 0.9)
	end
	return plaza
end

local function buildResearchFacility(world: Folder)
	local f = folder("ResearchFacility", world)
	local at = CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(22.5), 0) * CFrame.new(0, 0, 66)
	f:SetAttribute("Origin", at.Position)
	part({ size = Vector3.new(26, 0.6, 18), cf = at * CFrame.new(0, 0.3, 0), color = C.concrete, material = Enum.Material.Concrete, parent = f })
	-- curved roof shell with an open front
	for i = -4, 4 do
		local a = i / 4 * math.rad(80)
		deco({
			size = Vector3.new(26, 1, 6.6),
			cf = at * CFrame.new(0, 2, 0) * CFrame.Angles(a, 0, 0) * CFrame.new(0, 9, 0),
			color = if i % 2 == 0 then Color3.fromRGB(216, 222, 230) else Color3.fromRGB(190, 198, 210),
			material = Enum.Material.SmoothPlastic,
			parent = f,
		})
	end
	deco({ size = Vector3.new(26, 12, 1), cf = at * CFrame.new(0, 6, 9), color = C.wallLight, material = Enum.Material.Metal, parent = f })
	local desk = part({ size = Vector3.new(8, 3, 3), cf = at * CFrame.new(0, 2.1, 3), color = C.darkSteel, material = Enum.Material.Metal, parent = f, name = "ResearchConsole" })
	for i = -1, 1 do
		local scr = deco({ size = Vector3.new(2.4, 1.6, 0.15), cf = at * CFrame.new(i * 2.6, 4.6, 3.8) * CFrame.Angles(math.rad(-12), 0, 0), color = C.screen, material = Enum.Material.Neon, parent = f, shadow = false })
		sign(scr, Enum.NormalId.Back, ({ "DATA", "BLUEPRINTS", "TECH" })[i + 2], C.cyan)
	end
	local dish = deco({ size = Vector3.new(1, 6, 6), cf = at * CFrame.new(9, 15, 4) * CFrame.Angles(0, 0, math.rad(60)), color = C.paper, material = Enum.Material.SmoothPlastic, shape = Enum.PartType.Cylinder, parent = f })
	local _ = dish
	local glow = deco({ size = Vector3.new(1, 1, 1), cf = at * CFrame.new(0, 10, 0), color = C.cyan, material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = f, shadow = false })
	light(glow, Color3.fromRGB(140, 220, 255), 24, 1.2)
	CollectionService:AddTag(glow, "Blinker")
	prompt(desk, "Research", "Research Facility", "Research")
	local board = deco({ size = Vector3.new(12, 2, 0.4), cf = at * CFrame.new(0, 12.5, -8.6), color = C.black, parent = f })
	sign(board, Enum.NormalId.Back, "RESEARCH FACILITY", C.cyan, C.black)
end

local function buildShowcase(world: Folder)
	local f = folder("Showcase", world)
	local at = CFrame.Angles(0, math.rad(22.5 + 180), 0) * CFrame.new(0, 0, 66)
	f:SetAttribute("Origin", at.Position)
	part({ size = Vector3.new(30, 0.6, 14), cf = at * CFrame.new(0, 0.3, 0), color = C.concrete, material = Enum.Material.Concrete, parent = f })
	for i = 1, 3 do
		local x = (i - 2) * 9
		local h = ({ 3, 4.5, 3 })[i]
		local ped = part({ size = Vector3.new(h, 6, 6), cf = at * CFrame.new(x, h / 2 + 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.darkSteel, material = Enum.Material.Metal, shape = Enum.PartType.Cylinder, parent = f, name = "Pedestal" .. i })
		ped:SetAttribute("Top", (at * CFrame.new(x, h + 0.6, 0) * CFrame.Angles(0, math.pi, 0)).Position)
		deco({ size = Vector3.new(0.3, 6.4, 6.4), cf = at * CFrame.new(x, h + 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.amber, material = Enum.Material.Neon, shape = Enum.PartType.Cylinder, parent = f, shadow = false })
		local lampPost = deco({ size = Vector3.new(0.4, 12, 0.4), cf = at * CFrame.new(x, 6, 5), color = C.darkSteel, material = Enum.Material.Metal, parent = f })
		local _ = lampPost
		local spot = deco({ size = Vector3.new(1, 1, 1.4), cf = at * CFrame.new(x, 12, 4.4), color = C.black, material = Enum.Material.Metal, parent = f })
		local sl = Instance.new("SpotLight")
		sl.Face = Enum.NormalId.Front
		sl.Angle = 50
		sl.Range = 16
		sl.Brightness = 3
		sl.Color = ERA1.light
		spot.CFrame = CFrame.lookAt(spot.Position, (at * CFrame.new(x, h, 0)).Position)
		sl.Parent = spot
	end
	local board = deco({ size = Vector3.new(14, 2, 0.4), cf = at * CFrame.new(0, 9, -7), color = C.black, parent = f })
	sign(board, Enum.NormalId.Back, "ROBOT SHOWCASE", C.amber, C.black)
end

-- Workshop plot ------------------------------------------------------------------------------

local function buildBench(cf: CFrame, f: Folder)
	local b = folder("Bench", f)
	local c = cf * CFrame.new(PlotLayout.BenchCenter)
	local top = part({ size = Vector3.new(10, 0.7, 6.4), cf = c * CFrame.new(0, 3.25, 0), color = C.wood, material = Enum.Material.WoodPlanks, parent = b, name = "BenchTop" })
	deco({ size = Vector3.new(10.2, 0.25, 6.6), cf = c * CFrame.new(0, 2.85, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = b })
	for _, x in { -4.4, 4.4 } do
		for _, z in { -2.6, 2.6 } do
			part({ size = Vector3.new(0.7, 2.9, 0.7), cf = c * CFrame.new(x, 1.45, z), color = C.darkSteel, material = Enum.Material.Metal, parent = b })
		end
	end
	-- drawers with handles on the player side
	for i = -1, 1 do
		local d = deco({ size = Vector3.new(2.6, 1.6, 0.2), cf = c * CFrame.new(i * 2.8, 1.9, -3.1), color = C.teal, material = Enum.Material.Metal, parent = b })
		deco({ size = Vector3.new(1, 0.18, 0.18), cf = d.CFrame * CFrame.new(0, 0.3, -0.16), color = C.steel, material = Enum.Material.Metal, parent = b, shadow = false })
	end
	-- turntable the robot stands on
	deco({ size = Vector3.new(0.3, 5, 5), cf = c * CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.steel, material = Enum.Material.DiamondPlate, shape = Enum.PartType.Cylinder, parent = b })
	deco({ size = Vector3.new(0.32, 5.2, 5.2), cf = c * CFrame.new(0, 3.72, 0) * CFrame.Angles(0, 0, math.rad(90)), color = C.hazard, material = Enum.Material.SmoothPlastic, shape = Enum.PartType.Cylinder, parent = b, shadow = false })
	-- pegboard with tools behind the bench
	local peg = deco({ size = Vector3.new(9, 4.5, 0.3), cf = c * CFrame.new(0, 6.4, 4.4), color = C.cork, material = Enum.Material.Wood, parent = b })
	for i = 0, 4 do
		local x = -3.4 + i * 1.7
		deco({ size = Vector3.new(0.25, 1.8 - (i % 2) * 0.5, 0.25), cf = peg.CFrame * CFrame.new(x, 0.3, -0.3), color = if i % 2 == 0 then C.red else C.steel, material = Enum.Material.Metal, parent = b, shadow = false })
	end
	pipe((c * CFrame.new(-4.6, 3.6, 4.4)).Position, (c * CFrame.new(-4.6, 9, 4.4)).Position, 0.22, C.darkSteel, b)
	-- swing-arm lamp over the bench
	local arm = deco({ size = Vector3.new(0.3, 0.3, 4.5), cf = c * CFrame.new(3.8, 9, 2.2), color = C.darkSteel, material = Enum.Material.Metal, parent = b })
	local _ = arm
	local lamp = deco({ size = Vector3.new(1.6, 0.8, 1.6), cf = c * CFrame.new(3.8, 8.6, 0.2), color = C.amber, material = Enum.Material.Metal, parent = b })
	local sl = Instance.new("SpotLight")
	sl.Face = Enum.NormalId.Bottom
	sl.Angle = 70
	sl.Range = 14
	sl.Brightness = 2.2
	sl.Color = ERA1.light
	sl.Shadows = true
	sl.Parent = lamp
	-- vise on the corner
	deco({ size = Vector3.new(1.2, 0.8, 1), cf = c * CFrame.new(-4.2, 4, -2), color = C.red, material = Enum.Material.Metal, parent = b })
	return top
end

local function buildConveyor(cf: CFrame, f: Folder)
	local c = folder("Conveyor", f)
	local a, z = PlotLayout.ConveyorStart, PlotLayout.ConveyorStart.Z
	local e = PlotLayout.ConveyorEnd
	local len = e.X - a.X
	local mid = (a.X + e.X) / 2
	part({ size = Vector3.new(len, 0.4, 3.4), cf = cf * CFrame.new(mid, 3.0, z), color = C.black, material = Enum.Material.Rubber, parent = c, name = "Belt" })
	for _, side in { -1, 1 } do
		deco({ size = Vector3.new(len, 0.9, 0.35), cf = cf * CFrame.new(mid, 3.15, z + side * 1.9), color = C.hazard, material = Enum.Material.Metal, parent = c })
	end
	local n = math.floor(len / 1.6)
	for i = 0, n do
		local x = a.X + i * (len / n)
		local roller = deco({ size = Vector3.new(3.3, 0.7, 0.7), cf = cf * CFrame.new(x, 2.75, z) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(0, 0, 0), color = C.steel, material = Enum.Material.Metal, shape = Enum.PartType.Cylinder, parent = c, shadow = false, name = "Roller" })
		roller.CFrame = cf * CFrame.new(x, 2.75, z) * CFrame.Angles(0, math.rad(90), 0)
		CollectionService:AddTag(roller, "ConveyorRoller")
	end
	for i = 0, 3 do
		local x = a.X + 1 + i * (len - 2) / 3
		part({ size = Vector3.new(0.6, 2.8, 3), cf = cf * CFrame.new(x, 1.4, z), color = C.darkSteel, material = Enum.Material.Metal, parent = c })
	end
	-- chute through the wall, sloping down onto the belt
	local mouth = PlotLayout.ChuteMouth
	local top = Vector3.new(mouth.X, mouth.Y - 1.6, z)
	local bottom = Vector3.new(a.X, 3.6, z)
	local slope = bottom - top
	local chuteCf = cf * CFrame.lookAt((top + bottom) / 2, bottom) * CFrame.Angles(0, math.rad(90), 0)
	deco({ size = Vector3.new(slope.Magnitude, 0.4, 4.2), cf = chuteCf, color = C.steel, material = Enum.Material.DiamondPlate, parent = c, name = "Chute" })
	for _, side in { -1, 1 } do
		deco({ size = Vector3.new(slope.Magnitude, 1.6, 0.3), cf = chuteCf * CFrame.new(0, 0.6, side * 2.15), color = C.hazard, material = Enum.Material.Metal, parent = c })
	end
	local frame = deco({ size = Vector3.new(1, 6, 6), cf = cf * CFrame.new(mouth.X - 0.6, mouth.Y + 0.4, z), color = C.darkSteel, material = Enum.Material.Metal, parent = c })
	local _2 = frame
	local flap = deco({ size = Vector3.new(0.25, 4.4, 4.2), cf = cf * CFrame.new(mouth.X + 0.1, mouth.Y + 0.4, z), color = C.rust, material = Enum.Material.CorrodedMetal, parent = c, name = "ChuteFlap" })
	flap:SetAttribute("Hinge", flap.CFrame * CFrame.new(0, 2.2, 0))
	CollectionService:AddTag(flap, "ChuteFlap")
	local beacon = deco({ size = Vector3.new(0.8, 0.8, 0.8), cf = cf * CFrame.new(mouth.X - 0.2, mouth.Y + 3.8, z), color = C.amber, material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = c, shadow = false, name = "ChuteBeacon" })
	CollectionService:AddTag(beacon, "Blinker")
	local sign_ = deco({ size = Vector3.new(0.2, 1.2, 4), cf = cf * CFrame.new(mouth.X - 0.05, mouth.Y + 5.1, z), color = C.black, parent = c })
	sign(sign_, Enum.NormalId.Right, "SALVAGE IN", C.hazard)
end

local function buildWalls(cf: CFrame, f: Folder, index: number)
	local w = folder("Walls", f)
	local H = 14
	-- back and side walls
	part({ size = Vector3.new(64, H, 1.2), cf = cf * CFrame.new(0, H / 2, 30), color = C.wall, material = Enum.Material.Metal, parent = w })
	part({ size = Vector3.new(1.2, H, 60), cf = cf * CFrame.new(-32, H / 2, 0), color = C.wall, material = Enum.Material.Metal, parent = w })
	part({ size = Vector3.new(1.2, H, 60), cf = cf * CFrame.new(32, H / 2, 0), color = C.wall, material = Enum.Material.Metal, parent = w })
	-- front: low walls either side of a wide entrance
	part({ size = Vector3.new(22, 3, 1.2), cf = cf * CFrame.new(-21, 1.5, -30), color = C.wallLight, material = Enum.Material.Metal, parent = w })
	part({ size = Vector3.new(22, 3, 1.2), cf = cf * CFrame.new(21, 1.5, -30), color = C.wallLight, material = Enum.Material.Metal, parent = w })
	-- trim bands and panel seams
	for _, y in { 0.6, 6.5, H - 0.4 } do
		deco({ size = Vector3.new(64, 0.5, 1.4), cf = cf * CFrame.new(0, y, 30), color = ERA1.trim, material = Enum.Material.Metal, parent = w, shadow = false })
		deco({ size = Vector3.new(1.4, 0.5, 60), cf = cf * CFrame.new(-32, y, 0), color = ERA1.trim, material = Enum.Material.Metal, parent = w, shadow = false })
		deco({ size = Vector3.new(1.4, 0.5, 60), cf = cf * CFrame.new(32, y, 0), color = ERA1.trim, material = Enum.Material.Metal, parent = w, shadow = false })
	end
	for i = -3, 3 do
		deco({ size = Vector3.new(0.3, H, 1.4), cf = cf * CFrame.new(i * 9, H / 2, 29.9), color = C.darkSteel, material = Enum.Material.Metal, parent = w, shadow = false })
	end
	-- pipes along the back wall
	pipe((cf * CFrame.new(-31, 11.5, 29)).Position, (cf * CFrame.new(31, 11.5, 29)).Position, 0.45, C.copper, w)
	pipe((cf * CFrame.new(-31, 12.6, 28.9)).Position, (cf * CFrame.new(31, 12.6, 28.9)).Position, 0.3, C.darkSteel, w)
	for _, x in { -24, -6, 12, 26 } do
		pipe((cf * CFrame.new(x, 0.3, 28.9)).Position, (cf * CFrame.new(x, 11.5, 28.9)).Position, 0.3, C.copper, w)
		deco({ size = Vector3.new(1.2, 1.2, 1.2), cf = cf * CFrame.new(x, 11.5, 28.9), color = C.darkSteel, material = Enum.Material.Metal, shape = Enum.PartType.Ball, parent = w, shadow = false })
	end
	-- wall fans
	for _, x in { -18, 18 } do
		local housing = deco({ size = Vector3.new(4, 4, 0.6), cf = cf * CFrame.new(x, 9, 29.2), color = C.darkSteel, material = Enum.Material.Metal, parent = w })
		bolts(housing.CFrame * CFrame.new(0, 0, -0.35), 3.4, 3.4, w)
		local hub = deco({ size = Vector3.new(0.5, 0.8, 0.8), cf = cf * CFrame.new(x, 9, 28.7) * CFrame.Angles(0, math.rad(90), 0), color = C.steel, material = Enum.Material.Metal, shape = Enum.PartType.Cylinder, parent = w, shadow = false, name = "Fan" })
		CollectionService:AddTag(hub, "Fan")
		for k = 0, 2 do
			local blade = deco({ size = Vector3.new(0.1, 3.2, 0.7), cf = hub.CFrame * CFrame.Angles(math.rad(k * 120), 0, 0) * CFrame.new(0, 0.8, 0), color = C.wallLight, material = Enum.Material.Metal, parent = hub, shadow = false, name = "Blade" })
			local _b = blade
		end
	end
	-- hanging lamps
	for _, p in { Vector3.new(-14, 12, 4), Vector3.new(14, 12, 4), Vector3.new(0, 12.5, -12) } do
		deco({ size = Vector3.new(0.15, 2, 0.15), cf = cf * CFrame.new(p + Vector3.new(0, 1.5, 0)), color = C.black, parent = w, shadow = false })
		local shade = deco({ size = Vector3.new(2.2, 0.8, 2.2), cf = cf * CFrame.new(p), color = C.darkSteel, material = Enum.Material.Metal, parent = w })
		local bulb = deco({ size = Vector3.new(0.8, 0.8, 0.8), cf = cf * CFrame.new(p - Vector3.new(0, 0.5, 0)), color = Color3.fromRGB(255, 226, 180), material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = w, shadow = false })
		local _s = shade
		light(bulb, ERA1.light, 30, 1.1, p.Z == -12)
	end
	-- entrance arch with the owner sign
	local s = PlotLayout.Sign
	for _, x in { -8.5, 8.5 } do
		part({ size = Vector3.new(1.2, 11, 1.2), cf = cf * s * CFrame.new(x, 5.5, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = w })
		deco({ size = Vector3.new(1.4, 1.2, 1.4), cf = cf * s * CFrame.new(x, 0.6, 0), color = C.hazard, material = Enum.Material.Metal, parent = w })
	end
	local board = deco({ size = Vector3.new(18, 2.6, 0.6), cf = cf * s * CFrame.new(0, 10.6, 0), color = C.black, material = Enum.Material.Metal, parent = w, name = "SignBoard" })
	bolts(board.CFrame * CFrame.new(0, 0, -0.35), 17, 2, w)
	local label = sign(board, Enum.NormalId.Front, ("WORKSHOP %d — OPEN"):format(index), ERA1.accent, nil, "OwnerText")
	local _l = label
end

local function buildFloor(cf: CFrame, f: Folder)
	local fl = folder("Floor", f)
	part({ size = Vector3.new(64, 1, 60), cf = cf * CFrame.new(0, -0.48, 0), color = ERA1.floor, material = Enum.Material.Concrete, parent = fl, name = "FloorSlab" })
	-- walkway markings
	for _, x in { -3, 3 } do
		deco({ size = Vector3.new(0.35, 0.05, 28), cf = cf * CFrame.new(x, 0.03, -14), color = C.hazard, parent = fl, shadow = false })
	end
	-- hazard pad around the bench
	for i = 0, 11 do
		deco({
			size = Vector3.new(1.4, 0.05, 0.6),
			cf = cf * CFrame.new(-7.7 + i * 1.4, 0.03, 9.6),
			color = if i % 2 == 0 then C.hazard else C.black,
			parent = fl,
			shadow = false,
		})
	end
	-- floor plates near the conveyor
	deco({ size = Vector3.new(20, 0.06, 6), cf = cf * CFrame.new(-14, 0.03, 14), color = C.steel, material = Enum.Material.DiamondPlate, parent = fl, shadow = false })
	deco({ size = Vector3.new(2.4, 0.06, 2.4), cf = cf * CFrame.new(-8, 0.04, -4), color = C.darkSteel, material = Enum.Material.DiamondPlate, parent = fl, shadow = false, name = "Drain" })
end

local function buildFixtures(cf: CFrame, f: Folder)
	local fx = folder("Fixtures", f)
	-- Tool cabinet (upgrades)
	local tc = cf * PlotLayout.ToolCabinet
	local cab = part({ size = Vector3.new(5, 7, 2.4), cf = tc * CFrame.new(0, 3.5, 0), color = C.red, material = Enum.Material.Metal, parent = fx, name = "ToolCabinet" })
	for i = 0, 3 do
		local d = deco({ size = Vector3.new(4.4, 0.9, 0.15), cf = tc * CFrame.new(0, 0.9 + i * 1.05, -1.25), color = Color3.fromRGB(180, 56, 50), material = Enum.Material.Metal, parent = fx })
		deco({ size = Vector3.new(1.8, 0.15, 0.15), cf = d.CFrame * CFrame.new(0, 0.1, -0.12), color = C.steel, material = Enum.Material.Metal, parent = fx, shadow = false })
	end
	local scr = deco({ size = Vector3.new(4, 2, 0.12), cf = tc * CFrame.new(0, 5.6, -1.27), color = C.screen, material = Enum.Material.Neon, parent = fx, shadow = false, name = "UpgradeScreen" })
	sign(scr, Enum.NormalId.Front, "⬆ UPGRADES", C.cyan)
	prompt(cab, "Upgrade tools", "Tool Cabinet", "Upgrades")

	-- Salvage order board
	local sb = cf * PlotLayout.SalvageBoard
	part({ size = Vector3.new(0.5, 6, 0.5), cf = sb * CFrame.new(-2.4, 3, 0.3), color = C.darkSteel, material = Enum.Material.Metal, parent = fx })
	part({ size = Vector3.new(0.5, 6, 0.5), cf = sb * CFrame.new(2.4, 3, 0.3), color = C.darkSteel, material = Enum.Material.Metal, parent = fx })
	local board = part({ size = Vector3.new(5.4, 3.4, 0.3), cf = sb * CFrame.new(0, 4.6, 0), color = C.screen, material = Enum.Material.Neon, parent = fx, name = "SalvageBoard" })
	sign(board, Enum.NormalId.Front, "SALVAGE ORDERS", C.amber)
	prompt(board, "Order salvage", "Salvage Board", "Salvage")

	-- Contract board
	local cb = cf * PlotLayout.ContractBoard
	part({ size = Vector3.new(4.6, 3.4, 0.3), cf = cb * CFrame.new(0, 4.4, 0), color = C.cork, material = Enum.Material.Wood, parent = fx, name = "ContractBoard" })
	for i = 0, 5 do
		local x, y = -1.5 + (i % 3) * 1.5, 5 - math.floor(i / 3) * 1.4
		deco({ size = Vector3.new(1.1, 1, 0.05), cf = cb * CFrame.new(x, y, -0.18) * CFrame.Angles(0, 0, math.rad((i * 37) % 9 - 4)), color = C.paper, parent = fx, shadow = false })
		deco({ size = Vector3.new(0.18, 0.18, 0.1), cf = cb * CFrame.new(x, y + 0.4, -0.22), color = if i % 2 == 0 then C.red else C.cyan, material = Enum.Material.Neon, parent = fx, shadow = false, shape = Enum.PartType.Ball })
	end
	part({ size = Vector3.new(0.4, 2.8, 0.4), cf = cb * CFrame.new(0, 1.4, 0.2), color = C.darkSteel, parent = fx })
	prompt(fx:FindFirstChild("ContractBoard") :: BasePart, "View contracts", "Contract Board", "Contracts")

	-- Archive terminal
	local at = cf * PlotLayout.ArchiveTerminal
	local con = part({ size = Vector3.new(3, 3.4, 2), cf = at * CFrame.new(0, 1.7, 0), color = C.wall, material = Enum.Material.Metal, parent = fx, name = "ArchiveTerminal" })
	local ascr = deco({ size = Vector3.new(2.6, 1.8, 0.12), cf = at * CFrame.new(0, 4.2, -0.4) * CFrame.Angles(math.rad(-15), 0, 0), color = C.screen, material = Enum.Material.Neon, parent = fx, shadow = false })
	sign(ascr, Enum.NormalId.Front, "BLUEPRINTS", C.cyan)
	prompt(con, "Open archive", "Blueprint Archive", "Archive")

	-- Storage container
	local st = cf * PlotLayout.StorageContainer
	local box = part({ size = Vector3.new(14, 7, 6.5), cf = st * CFrame.new(0, 3.5, 0), color = C.teal, material = Enum.Material.Metal, parent = fx, name = "StorageContainer" })
	for i = -6, 6 do
		deco({ size = Vector3.new(0.4, 6.6, 6.7), cf = st * CFrame.new(i, 3.5, 0), color = Color3.fromRGB(34, 128, 138), material = Enum.Material.Metal, parent = fx, shadow = false })
	end
	local plate = deco({ size = Vector3.new(5, 1.4, 0.1), cf = st * CFrame.new(0, 5.4, -3.3), color = C.black, parent = fx, shadow = false })
	sign(plate, Enum.NormalId.Front, "ROBOT STORAGE", C.paper)
	prompt(box, "Manage robots", "Storage", "Workshop")

	-- Display shelf
	local shelf = folder("DisplayShelf", fx)
	for tier = 0, 1 do
		part({ size = Vector3.new(4, 0.5, 31), cf = cf * CFrame.new(28.6, 1.1 + tier * 4.2, 4.5), color = C.woodDark, material = Enum.Material.WoodPlanks, parent = shelf })
		deco({ size = Vector3.new(0.2, 0.3, 31), cf = cf * CFrame.new(26.6, 1.25 + tier * 4.2, 4.5), color = ERA1.accent, material = Enum.Material.Neon, parent = shelf, shadow = false })
	end
	for _, z in { -11, 4.5, 20 } do
		part({ size = Vector3.new(0.5, 9, 0.5), cf = cf * CFrame.new(26.9, 4.5, z), color = C.darkSteel, material = Enum.Material.Metal, parent = shelf })
	end
	local shelfSign = deco({ size = Vector3.new(0.2, 1.2, 6), cf = cf * CFrame.new(31.2, 10.5, 4.5), color = C.black, parent = shelf })
	sign(shelfSign, Enum.NormalId.Left, "COLLECTION", ERA1.accent)

	-- decoration: crates, barrels, a workshop number stencil
	for i, p in { Vector3.new(-27, 1.25, -24), Vector3.new(-24.4, 1.25, -24.6), Vector3.new(-26, 3.75, -24.2), Vector3.new(27, 1.25, 26) } do
		local crate = part({ size = Vector3.new(2.5, 2.5, 2.5), cf = cf * CFrame.new(p) * CFrame.Angles(0, math.rad(i * 17), 0), color = C.wood, material = Enum.Material.WoodPlanks, parent = fx })
		deco({ size = Vector3.new(2.6, 0.3, 2.6), cf = crate.CFrame, color = C.woodDark, material = Enum.Material.Wood, parent = fx, shadow = false })
	end
	for i, p in { Vector3.new(-29, 1.6, 24), Vector3.new(-26.8, 1.6, 25.2), Vector3.new(29, 1.6, -26) } do
		part({ size = Vector3.new(3.2, 2.2, 2.2), cf = cf * CFrame.new(p) * CFrame.Angles(0, 0, math.rad(90)), color = if i == 2 then C.hazard else C.red, material = Enum.Material.Metal, shape = Enum.PartType.Cylinder, parent = fx })
	end
end

-- Stations that unlock through research. Clients ghost them until unlocked.
local function buildStations(cf: CFrame, f: Folder)
	local s = folder("Stations", f)

	-- Parts sorter: hopper, shaker and three bins
	local sorter = folder("Sorter", s)
	sorter:SetAttribute("Gate", "parts_sorter")
	local m = cf * PlotLayout.Stations.sorter.machine
	part({ size = Vector3.new(6, 3, 4), cf = m * CFrame.new(0, 1.5, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = sorter, name = "Base" })
	part({ size = Vector3.new(4.5, 2.6, 4), cf = m * CFrame.new(0, 4.3, 0), color = C.hazard, material = Enum.Material.Metal, parent = sorter, name = "Hopper", wedge = false })
	deco({ size = Vector3.new(5, 0.4, 4.4), cf = m * CFrame.new(0, 5.8, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = sorter })
	for i = -1, 1 do
		local bin = part({ size = Vector3.new(1.8, 1.6, 1.8), cf = m * CFrame.new(i * 2, 0.8, -3.2), color = ({ C.red, C.cyan, C.green })[i + 2], material = Enum.Material.Metal, parent = sorter, name = "Bin" })
		local _ = bin
	end
	local sl = deco({ size = Vector3.new(0.6, 0.6, 0.6), cf = m * CFrame.new(2.4, 6.2, 1.6), color = C.green, material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = sorter, shadow = false })
	CollectionService:AddTag(sl, "Blinker")

	-- Research desk: desk, monitors and an antenna
	local research = folder("Research", s)
	research:SetAttribute("Gate", "research_desk")
	local r = cf * PlotLayout.Stations.research.machine
	part({ size = Vector3.new(6, 0.5, 3.4), cf = r * CFrame.new(0, 3, 0), color = C.wood, material = Enum.Material.WoodPlanks, parent = research, name = "Desk" })
	for _, x in { -2.6, 2.6 } do
		part({ size = Vector3.new(0.5, 3, 3), cf = r * CFrame.new(x, 1.5, 0), color = C.darkSteel, material = Enum.Material.Metal, parent = research })
	end
	for i = -1, 1 do
		local scr = deco({ size = Vector3.new(1.7, 1.2, 0.15), cf = r * CFrame.new(i * 1.85, 4.1, 0.9) * CFrame.Angles(math.rad(-8), math.rad(-i * 12), 0), color = C.screen, material = Enum.Material.Neon, parent = research, shadow = false })
		local _ = scr
	end
	deco({ size = Vector3.new(0.2, 4, 0.2), cf = r * CFrame.new(2.6, 5.3, 1.4), color = C.steel, material = Enum.Material.Metal, parent = research })
	local tip = deco({ size = Vector3.new(0.5, 0.5, 0.5), cf = r * CFrame.new(2.6, 7.4, 1.4), color = C.cyan, material = Enum.Material.Neon, shape = Enum.PartType.Ball, parent = research, shadow = false })
	CollectionService:AddTag(tip, "Blinker")

	-- Restoration line: a belt along the back wall with two arm posts
	local line = folder("Line", s)
	line:SetAttribute("Gate", "restoration_line")
	local a, b = PlotLayout.LineStart, PlotLayout.LineEnd
	local len = b.X - a.X
	part({ size = Vector3.new(len + 4, 0.4, 3), cf = cf * CFrame.new((a.X + b.X) / 2, 2.8, a.Z), color = C.black, material = Enum.Material.Rubber, parent = line, name = "LineBelt" })
	part({ size = Vector3.new(len + 4, 2.6, 2.6), cf = cf * CFrame.new((a.X + b.X) / 2, 1.3, a.Z), color = C.darkSteel, material = Enum.Material.Metal, parent = line })
	for _, side in { -1, 1 } do
		deco({ size = Vector3.new(len + 4, 0.7, 0.3), cf = cf * CFrame.new((a.X + b.X) / 2, 3.1, a.Z + side * 1.6), color = C.hazard, material = Enum.Material.Metal, parent = line })
	end
	for i, x in { -10, 6 } do
		local post = part({ size = Vector3.new(1.4, 7, 1.4), cf = cf * CFrame.new(x, 3.5, a.Z + 2.6), color = C.hazard, material = Enum.Material.Metal, parent = line, name = "ArmPost" .. i })
		local _ = post
	end
end

-- Era 2 gantry crane and hydraulics, revealed by the Industrial Licence.
local function buildIndustrial(cf: CFrame, f: Folder)
	local ind = folder("Industrial", f)
	ind:SetAttribute("Gate", "industrial_licence")
	for _, x in { -30, 30 } do
		part({ size = Vector3.new(1.4, 16, 1.4), cf = cf * CFrame.new(x, 8, 22), color = ERA2.trim, material = Enum.Material.Metal, parent = ind })
	end
	part({ size = Vector3.new(62, 1.4, 1.6), cf = cf * CFrame.new(0, 16, 22), color = ERA2.trim, material = Enum.Material.Metal, parent = ind, name = "Gantry" })
	local trolley = part({ size = Vector3.new(3, 1.4, 2.4), cf = cf * CFrame.new(-6, 15, 22), color = C.darkSteel, material = Enum.Material.Metal, parent = ind, name = "Trolley" })
	local _ = trolley
	deco({ size = Vector3.new(0.2, 6, 0.2), cf = cf * CFrame.new(-6, 11.5, 22), color = C.black, parent = ind })
	deco({ size = Vector3.new(1.6, 1, 1.6), cf = cf * CFrame.new(-6, 8.2, 22), color = ERA2.trim, material = Enum.Material.Metal, parent = ind })
	for _, z in { -14, -20 } do
		part({ size = Vector3.new(1.6, 5, 1.6), cf = cf * CFrame.new(-29.4, 2.5, z), color = C.steel, material = Enum.Material.Metal, parent = ind, shape = Enum.PartType.Block })
		deco({ size = Vector3.new(0.8, 3, 0.8), cf = cf * CFrame.new(-29.4, 6.4, z), color = C.paper, material = Enum.Material.Metal, parent = ind })
	end
	local stripe = deco({ size = Vector3.new(62, 0.06, 1), cf = cf * CFrame.new(0, 0.04, 20), color = ERA2.trim, parent = ind, shadow = false })
	local _s = stripe
end

-- Locked expansion plates show where a station will go and what unlocks it.
local function buildLockedPlates(cf: CFrame, f: Folder)
	local lp = folder("LockedPlates", f)
	local plates = {
		{ gate = "parts_sorter", at = PlotLayout.Stations.sorter.machine, size = Vector3.new(12, 0.1, 12), text = "PARTS SORTER\nResearch to unlock" },
		{ gate = "research_desk", at = PlotLayout.Stations.research.machine, size = Vector3.new(12, 0.1, 12), text = "RESEARCH DESK\nResearch to unlock" },
		{ gate = "restoration_line", at = CFrame.new(-2, 0, 25.5), size = Vector3.new(38, 0.1, 6), text = "RESTORATION LINE\nResearch to unlock" },
	}
	for _, d in plates do
		local p = deco({ size = d.size, cf = cf * d.at * CFrame.new(0, 0.05, 0), color = C.black, material = Enum.Material.DiamondPlate, parent = lp, shadow = false, name = "Plate", transparency = 0.2 })
		p:SetAttribute("Gate", d.gate)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Top
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 24
		g.LightInfluence = 0.3
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = d.text
		t.TextColor3 = C.hazard
		t.TextTransparency = 0.15
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Parent = g
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0.15, 0)
		pad.PaddingRight = UDim.new(0.15, 0)
		pad.PaddingTop = UDim.new(0.25, 0)
		pad.PaddingBottom = UDim.new(0.25, 0)
		pad.Parent = t
	end
end

local function buildPlot(index: number, plots: Folder): Folder
	local cf = PlotLayout.plotCFrame(index)
	local f = folder("Plot" .. index, plots)
	f:SetAttribute("Index", index)
	f:SetAttribute("OwnerId", 0)
	f:SetAttribute("PlotCFrame", cf)
	buildFloor(cf, f)
	buildWalls(cf, f, index)
	buildBench(cf, f)
	buildConveyor(cf, f)
	buildFixtures(cf, f)
	buildStations(cf, f)
	buildIndustrial(cf, f)
	buildLockedPlates(cf, f)
	return f
end

function WorldService.Init(_r: any) end

function WorldService.Start()
	setupLighting()
	local world = folder("World", workspace)
	buildPlaza(world)
	buildResearchFacility(world)
	buildShowcase(world)
	local plots = folder("Plots", workspace)
	for i = 1, PlotLayout.Count do
		buildPlot(i, plots)
	end
	local fx = folder("LocalFX", workspace) -- clients parent their cosmetic objects here
	local _ = fx
end

return WorldService
