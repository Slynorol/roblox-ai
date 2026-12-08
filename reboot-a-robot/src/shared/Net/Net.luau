--!strict
--[[
	Net (client side)
	All gameplay traffic uses two RemoteEvents in ReplicatedStorage.Remotes:
	  Action   client -> server  (action: string, ...args)
	  Message  server -> client  (kind: string, payload)
	The server's NetService owns validation and rate limiting.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local remotes: Folder? = nil
local handlers: { [string]: { (any) -> () } } = {}
local connected = false

local function folder(): Folder
	if not remotes then
		remotes = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	end
	return remotes :: Folder
end

function Net.send(action: string, ...: any)
	local ev = folder():WaitForChild("Action") :: RemoteEvent
	ev:FireServer(action, ...)
end

-- Registers a handler for one message kind. Messages that arrive before any
-- handler is connected are queued by Roblox until the first connection.
function Net.on(kind: string, fn: (any) -> ())
	local list = handlers[kind]
	if not list then
		list = {}
		handlers[kind] = list
	end
	table.insert(list, fn)
	if not connected then
		connected = true
		local ev = folder():WaitForChild("Message") :: RemoteEvent
		ev.OnClientEvent:Connect(function(k: string, payload: any)
			local l = handlers[k]
			if not l then
				return
			end
			for _, h in l do
				task.spawn(h, payload)
			end
		end)
	end
end

return Net
