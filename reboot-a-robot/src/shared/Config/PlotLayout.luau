--!strict
--[[
	PlotLayout
	Where everything sits in a workshop, in plot-local space. The server builds
	geometry from it and clients place robots, assistants and effects with it,
	so both always agree.

	Plot space: origin at floor level in the middle of the plot. Local -Z faces
	the central plaza (the open entrance); the player spawns near the entrance
	facing +Z, looking straight at the workbench.
]]

local PlotLayout = {}

PlotLayout.Size = Vector3.new(64, 0, 60)
PlotLayout.RingRadius = 120
PlotLayout.Count = 8

PlotLayout.Spawn = CFrame.new(0, 3, 1) * CFrame.Angles(0, math.pi, 0) -- facing +Z, toward the bench
PlotLayout.BenchCenter = Vector3.new(0, 0, 14)
PlotLayout.BenchTopY = 3.6
PlotLayout.BenchRobot = CFrame.new(0, 3.6, 14) -- faces -Z: toward the player and the plaza
PlotLayout.WorkCamera = { offset = Vector3.new(0, 5.4, -12.5), focus = Vector3.new(0, 2.6, 0) } -- relative to BenchRobot position
PlotLayout.WorkZoneRadius = 13 -- walk within this distance of the bench to start working

PlotLayout.ChuteMouth = Vector3.new(-30.6, 10, 14) -- opening in the left wall
PlotLayout.ConveyorStart = Vector3.new(-24, 3.6, 14)
PlotLayout.ConveyorEnd = Vector3.new(-4.6, 3.6, 14)

-- Interactive fixtures. Each one's front (LookVector) faces where players stand.
local function facing(pos: Vector3, toward: Vector3): CFrame
	return CFrame.lookAt(pos, Vector3.new(toward.X, pos.Y, toward.Z))
end
PlotLayout.ToolCabinet = facing(Vector3.new(10, 0, 12), Vector3.new(0, 0, 6))
PlotLayout.SalvageBoard = facing(Vector3.new(-30.6, 0, 4), Vector3.new(0, 0, 4))
PlotLayout.ContractBoard = facing(Vector3.new(-30.6, 0, -16), Vector3.new(0, 0, -16))
PlotLayout.ArchiveTerminal = facing(Vector3.new(21, 0, 22), Vector3.new(8, 0, 10))
PlotLayout.StorageContainer = facing(Vector3.new(21, 0, -19), Vector3.new(0, 0, -19))
PlotLayout.VisitorPoint = CFrame.new(0, 3, -24) * CFrame.Angles(0, math.pi, 0) -- looking into the workshop
PlotLayout.Sign = CFrame.new(0, 0, -29)

-- Display shelf along the right wall: 12 slots on two tiers.
PlotLayout.DisplaySlots = {} :: { CFrame }
for tier = 0, 1 do
	for i = 0, 5 do
		local z = -8 + i * 5
		table.insert(PlotLayout.DisplaySlots, CFrame.new(27.5, 1.4 + tier * 4.2, z) * CFrame.Angles(0, math.rad(90), 0)) -- faces -X, into the room
	end
end

--[[
	Stations. Each has a machine position and four worker spots where employed
	robots stand and animate. `unlock` names what makes the station usable.
]]
PlotLayout.Stations = {
	bench = {
		name = "Workbench Helpers",
		machine = CFrame.new(0, 0, 14),
		spots = { Vector3.new(-5.5, 0, 18), Vector3.new(5.5, 0, 18), Vector3.new(-6, 0, 9.5), Vector3.new(6, 0, 9.5) },
	},
	sorter = {
		name = "Parts Sorter",
		machine = CFrame.new(-19, 0, -6),
		spots = { Vector3.new(-14.5, 0, -6), Vector3.new(-19, 0, -1.5), Vector3.new(-23.5, 0, -6), Vector3.new(-19, 0, -10.5) },
	},
	research = {
		name = "Research Desk",
		machine = CFrame.new(15, 0, -6),
		spots = { Vector3.new(15, 0, -1.5), Vector3.new(10.5, 0, -6), Vector3.new(19.5, 0, -6), Vector3.new(15, 0, -10.5) },
	},
	line = {
		name = "Restoration Line",
		machine = CFrame.new(-2, 0, 26),
		spots = { Vector3.new(-14, 0, 22.5), Vector3.new(-6, 0, 22.5), Vector3.new(2, 0, 22.5), Vector3.new(10, 0, 22.5) },
	},
}

-- Worker spot i of a station, facing the machine (line workers face the belt).
function PlotLayout.spotCFrame(station: string, i: number): CFrame
	local st = PlotLayout.Stations[station]
	local pos = st.spots[((i - 1) % #st.spots) + 1]
	local target = st.machine.Position
	if station == "line" then
		target = Vector3.new(pos.X, 0, target.Z)
	end
	target = Vector3.new(target.X, pos.Y, target.Z)
	return CFrame.lookAt(pos, target)
end

PlotLayout.StationOrder = { "bench", "sorter", "research", "line" }

-- The restoration line belt (plot space), items travel start -> end.
PlotLayout.LineStart = Vector3.new(-18, 3.2, 26.5)
PlotLayout.LineEnd = Vector3.new(14, 3.2, 26.5)

-- World CFrame of a plot: on a ring around the plaza, local -Z toward it.
function PlotLayout.plotCFrame(index: number): CFrame
	local angle = (index - 1) / PlotLayout.Count * math.pi * 2
	local pos = Vector3.new(math.cos(angle), 0, math.sin(angle)) * PlotLayout.RingRadius
	return CFrame.lookAt(pos, Vector3.zero)
end

function PlotLayout.toWorld(index: number, local_: CFrame): CFrame
	return PlotLayout.plotCFrame(index) * local_
end

return PlotLayout
