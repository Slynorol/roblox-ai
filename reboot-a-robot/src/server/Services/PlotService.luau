--!strict
--[[
	PlotService
	Gives each player one of the eight workshop plots, spawns them facing their
	workbench, and replicates per-plot state for every client to render.

	Replication: state lives in JSON string attributes on workspace.Plots.PlotN
	so it streams with the plot and every client (owner and visitors) sees the
	same thing. Writers call PlotService.publish(player, key, value); updates are
	coalesced to at most one write per key per 0.1 s.

	  OwnerId, OwnerName      owner
	  Bench                   restoration job (RestorationService)
	  Robots                  display shelf and employed assistants (InventoryService)
	  Workshop                level, era, research, upgrades, line model (EconomyService)
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PlotLayout = require(Shared.Config.PlotLayout)
local GameConfig = require(Shared.Config.GameConfig)
local Validate = require(Shared.Utilities.Validate)
local Signal = require(Shared.Utilities.Signal)

local PlotService = {}

PlotService.Assigned = Signal.new() -- (player, index)

local registry: any
local plotOf: { [Player]: number } = {}
local ownerOf: { [number]: Player } = {}
local pending: { [Player]: { [string]: any } } = {}
local flushScheduled: { [Player]: boolean } = {}

function PlotService.Init(r: any)
	registry = r
end

local function folderFor(index: number): Folder
	return (workspace:WaitForChild("Plots") :: Folder):WaitForChild("Plot" .. index) :: Folder
end

function PlotService.indexOf(player: Player): number?
	return plotOf[player]
end

function PlotService.ownerOf(index: number): Player?
	return ownerOf[index]
end

function PlotService.folderOf(player: Player): Folder?
	local i = plotOf[player]
	return if i then folderFor(i) else nil
end

function PlotService.plotCFrame(player: Player): CFrame?
	local i = plotOf[player]
	return if i then PlotLayout.plotCFrame(i) else nil
end

-- True when the player's character is within `radius` of a plot-local point.
function PlotService.near(player: Player, localPos: Vector3, radius: number): boolean
	local cf = PlotService.plotCFrame(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cf or not root then
		return false
	end
	return (root.Position - (cf * CFrame.new(localPos)).Position).Magnitude <= radius
end

function PlotService.nearBench(player: Player): boolean
	return PlotService.near(player, PlotLayout.BenchCenter, GameConfig.Interaction.MaxBenchDistance)
end

local function flush(player: Player)
	flushScheduled[player] = nil
	local i = plotOf[player]
	local batch = pending[player]
	pending[player] = nil
	if not i or not batch then
		return
	end
	local f = folderFor(i)
	for key, value in batch do
		f:SetAttribute(key, if value == false then "" else HttpService:JSONEncode(value))
	end
end

-- value = false clears the attribute.
function PlotService.publish(player: Player, key: string, value: any)
	if not plotOf[player] then
		return
	end
	local batch = pending[player]
	if not batch then
		batch = {}
		pending[player] = batch
	end
	batch[key] = value
	if not flushScheduled[player] then
		flushScheduled[player] = true
		task.delay(0.1, flush, player)
	end
end

local function spawnAtPlot(player: Player)
	local i = plotOf[player]
	local char = player.Character
	if not i or not char then
		return
	end
	local root = char:WaitForChild("HumanoidRootPart", 5)
	if root then
		char:PivotTo(PlotLayout.plotCFrame(i) * PlotLayout.Spawn)
	end
end

function PlotService.sendHome(player: Player)
	spawnAtPlot(player)
end

local function assign(player: Player)
	if plotOf[player] then
		return
	end
	for i = 1, PlotLayout.Count do
		if not ownerOf[i] then
			plotOf[player] = i
			ownerOf[i] = player
			local f = folderFor(i)
			f:SetAttribute("OwnerId", player.UserId)
			f:SetAttribute("OwnerName", player.DisplayName)
			player:SetAttribute("PlotIndex", i)
			local label = f:FindFirstChild("OwnerText", true) :: TextLabel?
			if label then
				label.Text = (player.DisplayName .. "'s Workshop"):upper()
			end
			PlotService.Assigned:Fire(player, i)
			return
		end
	end
	-- More players than plots should be impossible with MaxPlayers = 8.
	player:Kick("This server is full. Please join another server.")
end

local function release(player: Player)
	local i = plotOf[player]
	if not i then
		return
	end
	plotOf[player] = nil
	ownerOf[i] = nil
	pending[player] = nil
	local f = folderFor(i)
	for _, key in { "Bench", "Robots", "Workshop" } do
		f:SetAttribute(key, "")
	end
	f:SetAttribute("OwnerId", 0)
	f:SetAttribute("OwnerName", "")
	local label = f:FindFirstChild("OwnerText", true) :: TextLabel?
	if label then
		label.Text = ("WORKSHOP %d — OPEN"):format(i)
	end
end

function PlotService.Start()
	-- Assign as soon as the profile is loaded so the workshop is ready on spawn.
	registry.PlayerDataService.Loaded:Connect(function(player)
		assign(player)
		spawnAtPlot(player)
	end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			task.defer(spawnAtPlot, player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterAdded:Connect(function()
			task.defer(spawnAtPlot, player)
		end)
	end
	Players.PlayerRemoving:Connect(release)

	local Net = registry.NetService
	-- Visiting is look-only: it moves your character to the visitor point.
	Net.on("Visit", nil, function(player: Player, _profile: any, userId: any)
		if not Validate.int(userId, 1, 2 ^ 53) then
			return
		end
		local target = Players:GetPlayerByUserId(userId)
		local index = target and plotOf[target]
		local char = player.Character
		if not index or not char or target == player then
			Net.deny(player, "That workshop is not open right now.")
			return
		end
		char:PivotTo(PlotLayout.plotCFrame(index) * PlotLayout.VisitorPoint)
		registry.AnalyticsService.custom(player, "visit")
	end)
	Net.on("GoHome", nil, function(player: Player)
		spawnAtPlot(player)
	end)
end

return PlotService
