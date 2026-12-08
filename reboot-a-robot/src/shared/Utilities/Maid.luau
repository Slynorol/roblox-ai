--!strict
-- Collects connections, instances and cleanup functions and releases them
-- together, so temporary objects never outlive their owner.

local Maid = {}
Maid.__index = Maid

export type Maid = typeof(setmetatable({} :: { _items: { any } }, Maid))

function Maid.new(): Maid
	return setmetatable({ _items = {} }, Maid)
end

function Maid.add<T>(self: Maid, item: T): T
	table.insert(self._items, item)
	return item
end

function Maid.clean(self: Maid)
	local items = self._items
	self._items = {}
	for i = #items, 1, -1 do
		local item: any = items[i]
		local t = typeof(item)
		if t == "RBXScriptConnection" then
			item:Disconnect()
		elseif t == "Instance" then
			item:Destroy()
		elseif t == "function" then
			local ok, err = pcall(item)
			if not ok then
				warn("[Maid] cleanup error: " .. tostring(err))
			end
		elseif t == "table" then
			if item.Disconnect then
				item:Disconnect()
			elseif item.Destroy then
				item:Destroy()
			elseif item.clean then
				item:clean()
			end
		end
	end
end

Maid.Destroy = Maid.clean

return Maid
