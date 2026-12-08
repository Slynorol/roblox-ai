--!strict
--[[
	Contracts
	Deterministic contract board logic. Progress is only counted for the
	contracts currently on the board, so taking a contract always means
	working toward it from that point.
]]

local List = require(script.Parent.Parent.Config.Contracts)
local Progression = require(script.Parent.Progression)

local Contracts = {}

Contracts.BoardSize = 3

local byId: { [string]: any } = {}
for _, c in List do
	byId[c.id] = c
end

function Contracts.def(id: string): any?
	return byId[id]
end

function Contracts.active(p: any): { any }
	local out = {}
	local era = Progression.era(p)
	for _, c in List do
		if #out >= Contracts.BoardSize then
			break
		end
		if not p.contracts.claimed[c.id] and c.era <= era and p.level >= c.level then
			table.insert(out, c)
		end
	end
	return out
end

local function matches(c: any, event: string, data: any): number
	local g = c.goal
	if g.type == "restore" and event == "restore" then
		return 1
	elseif g.type == "restore_model" and event == "restore" and data.model == g.model then
		return 1
	elseif g.type == "three_star" and event == "restore" and (data.quality or 0) >= 3 then
		return 1
	elseif g.type == "sell" and event == "sell" then
		return 1
	elseif g.type == "employ" and event == "employ" then
		return 1
	elseif g.type == "upgrade" and event == "upgrade" then
		return 1
	elseif g.type == "earn" and event == "earn" then
		return math.max(0, math.floor(data.amount or 0))
	end
	return 0
end

-- Returns ids of contracts that became complete with this event.
function Contracts.record(p: any, event: string, data: any): { string }
	local completed = {}
	for _, c in Contracts.active(p) do
		local before = p.contracts.progress[c.id] or 0
		if before >= c.goal.count then
			continue
		end
		local add = matches(c, event, data or {})
		if add > 0 then
			local now = math.min(c.goal.count, before + add)
			p.contracts.progress[c.id] = now
			if now >= c.goal.count then
				table.insert(completed, c.id)
			end
		end
	end
	return completed
end

function Contracts.isComplete(p: any, id: string): boolean
	local c = byId[id]
	return c ~= nil and (p.contracts.progress[id] or 0) >= c.goal.count
end

-- Claims a completed, on-board contract. Returns the reward or nil.
function Contracts.claim(p: any, id: string): any?
	local c = byId[id]
	if not c or p.contracts.claimed[id] or not Contracts.isComplete(p, id) then
		return nil
	end
	local onBoard = false
	for _, a in Contracts.active(p) do
		if a.id == id then
			onBoard = true
		end
	end
	if not onBoard then
		return nil
	end
	p.contracts.claimed[id] = true
	p.contracts.progress[id] = nil
	Progression.grant(p, c.reward)
	return c.reward
end

return Contracts
