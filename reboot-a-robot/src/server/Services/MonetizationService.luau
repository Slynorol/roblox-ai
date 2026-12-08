--!strict
--[[
	MonetizationService
	Game passes and fixed developer products from Config/Monetization.

	  - A pass or product with id 0 is disabled: never checked, never sold.
	  - Ownership is checked on the server (UserOwnsGamePassAsync) and cached;
	    a failed check counts as "not owned" and is retried on the next join.
	  - ProcessReceipt is idempotent: the PurchaseId is written into the
	    profile and saved before the purchase is reported as granted. A repeat
	    receipt for the same PurchaseId grants nothing.
	  - BuyPass / BuyProduct only open Roblox's purchase prompt.
]]

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monetization = require(Shared.Config.Monetization)
local Validate = require(Shared.Utilities.Validate)

local MonetizationService = {}

local registry: any
local owned: { [Player]: { [string]: boolean } } = {}
local MAX_RECEIPTS = 200

function MonetizationService.Init(r: any)
	registry = r
end

function MonetizationService.owned(player: Player): { [string]: boolean }
	return owned[player] or {}
end

local function refresh(player: Player)
	local set = {}
	for name, pass in Monetization.Passes do
		if pass.id > 0 then
			local ok, has = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.id)
			set[name] = ok and has == true
		end
	end
	owned[player] = set
	registry.EconomyService.sync(player)
	registry.InventoryService.publish(player)
end

local function productById(id: number): (string?, any)
	for name, prod in Monetization.Products do
		if prod.id > 0 and prod.id == id then
			return name, prod
		end
	end
	return nil, nil
end

local function trimReceipts(p: any)
	local list = {}
	for id, t in p.receipts do
		table.insert(list, { id = id, t = t })
	end
	if #list <= MAX_RECEIPTS then
		return
	end
	table.sort(list, function(a, b)
		return a.t < b.t
	end)
	for i = 1, #list - MAX_RECEIPTS do
		p.receipts[list[i].id] = nil
	end
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local p = player and registry.PlayerDataService.get(player)
	if not player or not p then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried on next join
	end
	local purchaseId = tostring(info.PurchaseId)
	if p.receipts[purchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already granted
	end
	local name, prod = productById(info.ProductId)
	if not name then
		warn("[Monetization] unknown product " .. tostring(info.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- grant and record together, then save before confirming
	registry.EconomyService.grant(player, prod.grant, "product_" .. name)
	p.receipts[purchaseId] = os.time()
	trimReceipts(p)
	if not registry.PlayerDataService.save(player, false) then
		-- undo so a retry can grant it again cleanly
		p.receipts[purchaseId] = nil
		p.components = math.max(0, p.components - (prod.grant.components or 0))
		p.research = math.max(0, p.research - (prod.grant.research or 0))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	registry.NetService.send(player, "Toast", { text = "Thank you! " .. prod.name .. " delivered.", kind = "bonus" })
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.Start()
	local Net = registry.NetService
	registry.PlayerDataService.Loaded:Connect(function(player: Player)
		task.spawn(refresh, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player] = nil
	end)
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if purchased then
			for _, pass in Monetization.Passes do
				if pass.id == passId then
					refresh(player)
					Net.send(player, "Toast", { text = "Thank you! " .. pass.name .. " is active.", kind = "bonus" })
				end
			end
		end
	end)
	MarketplaceService.ProcessReceipt = processReceipt

	Net.on("BuyPass", nil, function(player: Player, _p: any, name: any)
		if not Validate.id(name) or not Monetization.passEnabled(name) then
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, Monetization.Passes[name].id)
	end)
	Net.on("BuyProduct", nil, function(player: Player, _p: any, name: any)
		local prod = Validate.id(name) and Monetization.Products[name]
		if not prod or prod.id <= 0 then
			return
		end
		MarketplaceService:PromptProductPurchase(player, prod.id)
	end)
end

return MonetizationService
