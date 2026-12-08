--!strict
--[[
	ContractService
	ClaimContract(id): pays out a completed contract on the board. Progress
	itself is recorded by EconomyService.contractEvent.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Contracts = require(Shared.Systems.Contracts)
local Validate = require(Shared.Utilities.Validate)

local ContractService = {}

local registry: any

function ContractService.Init(r: any)
	registry = r
end

function ContractService.Start()
	local Net = registry.NetService
	Net.on("ClaimContract", nil, function(player: Player, p: any, id: any)
		if not Validate.id(id) then
			return
		end
		-- Contracts.claim pays through Progression; log it like any grant.
		local before = { credits = p.credits, components = p.components, research = p.research }
		local reward = Contracts.claim(p, id)
		if not reward then
			Net.deny(player, "That contract is not finished yet.")
			return
		end
		local A = registry.AnalyticsService
		A.economy(player, "source", "Credits", p.credits - before.credits, p.credits, "contract")
		A.economy(player, "source", "Components", p.components - before.components, p.components, "contract")
		A.economy(player, "source", "Research", p.research - before.research, p.research, "contract")
		A.custom(player, "contract_" .. id)
		Net.send(player, "ContractClaimed", { id = id, reward = reward })
		registry.EconomyService.sync(player)
	end)
end

return ContractService
