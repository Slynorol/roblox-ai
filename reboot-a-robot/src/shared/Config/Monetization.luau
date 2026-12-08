--!strict
--[[
	Monetization
	Game pass and developer product ids. An id of 0 means "not created yet":
	the pass is hidden from the shop and never checked, so the game runs with
	every value at 0. Create the items on the Creator Dashboard, then paste
	their ids here. Never invent ids.

	Design rules (see README): no paid randomness, nothing that skips the
	restoration gameplay itself, and every pass is a convenience or a cosmetic
	that a free player can match by playing.
]]

export type Pass = { id: number, name: string, description: string, price: string }
export type Product = { id: number, name: string, description: string, grant: { components: number?, research: number? } }

local Monetization = {}

Monetization.Passes = {
	StorageExpansion = {
		id = 0,
		name = "Storage Expansion",
		description = "+12 storage slots for restored robots.",
		price = "",
	},
	DisplayExpansion = {
		id = 0,
		name = "Grand Showroom",
		description = "+6 display shelf slots and a gold shelf trim.",
		price = "",
	},
	ExtraAssistants = {
		id = 0,
		name = "Extra Assistants",
		description = "+2 assistant slots for employed robots.",
		price = "",
	},
	OfflineBoost = {
		id = 0,
		name = "Night Shift",
		description = "+2 hours of offline production.",
		price = "",
	},
} :: { [string]: Pass }

-- Fixed bundles only: the player always knows exactly what they get.
Monetization.Products = {
	ComponentCrate = {
		id = 0,
		name = "Component Crate",
		description = "Exactly 50 Components.",
		grant = { components = 50 },
	},
} :: { [string]: Product }

-- Ordered list for UI.
Monetization.PassOrder = { "StorageExpansion", "DisplayExpansion", "ExtraAssistants", "OfflineBoost" }

function Monetization.passEnabled(name: string): boolean
	local p = Monetization.Passes[name]
	return p ~= nil and p.id > 0
end

return Monetization
