--!strict
--[[
	Contracts
	A fixed, ordered list: the board shows the first three unclaimed contracts
	the player qualifies for, so every player sees the same sequence. Goals:
	  restore        restore any robots
	  restore_model  restore a specific model
	  three_star     finish restorations at 3 stars
	  sell           sell robots
	  employ         employ robots at stations
	  upgrade        buy upgrade levels
	  earn           earn Credits from any source
]]

export type Contract = {
	id: string,
	era: number,
	level: number,
	client: string,
	title: string,
	goal: { type: string, count: number, model: string? },
	reward: { credits: number?, components: number?, research: number? },
}

local C: { Contract } = {
	{ id = "e1_first_steps", era = 1, level = 1, client = "Mayor Pemberton", title = "Restore 3 robots for the town fair", goal = { type = "restore", count = 3 }, reward = { credits = 60 } },
	{ id = "e1_roller_run", era = 1, level = 2, client = "Dot's Deliveries", title = "Restore 2 Roller Bots", goal = { type = "restore_model", model = "roller_bot", count = 2 }, reward = { credits = 140 } },
	{ id = "e1_shiny", era = 1, level = 2, client = "The Polish Club", title = "Finish 2 restorations at 3 stars", goal = { type = "three_star", count = 2 }, reward = { credits = 120 } },
	{ id = "e1_market", era = 1, level = 3, client = "Scrap Market", title = "Sell 5 robots", goal = { type = "sell", count = 5 }, reward = { credits = 220, components = 6 } },
	{ id = "e1_tools", era = 1, level = 3, client = "Old Hal", title = "Buy 4 upgrade levels", goal = { type = "upgrade", count = 4 }, reward = { components = 10 } },
	{ id = "e1_bolts", era = 1, level = 3, client = "Hal's Garage", title = "Restore 3 Bolt Bots", goal = { type = "restore_model", model = "bolt_bot", count = 3 }, reward = { credits = 400, components = 8 } },
	{ id = "e1_hire", era = 1, level = 4, client = "Workshop Guild", title = "Employ 2 robots", goal = { type = "employ", count = 2 }, reward = { credits = 300, research = 4 } },
	{ id = "e1_scrubbers", era = 1, level = 5, client = "Sudsy Laundromat", title = "Restore 2 Scrubber Bots", goal = { type = "restore_model", model = "scrubber_bot", count = 2 }, reward = { credits = 650, components = 15 } },
	{ id = "e1_earner", era = 1, level = 5, client = "Bank of Rivetville", title = "Earn 3,000 Credits", goal = { type = "earn", count = 3000 }, reward = { components = 25, research = 6 } },
	{ id = "e1_quality", era = 1, level = 6, client = "The Polish Club", title = "Finish 6 restorations at 3 stars", goal = { type = "three_star", count = 6 }, reward = { credits = 900, research = 8 } },
	{ id = "e1_clockwork", era = 1, level = 7, client = "Clocktower Society", title = "Restore 2 Clockwork Bots", goal = { type = "restore_model", model = "clockwork_bot", count = 2 }, reward = { credits = 1200, research = 10 } },
	{ id = "e1_loaders", era = 1, level = 9, client = "Rivetville Docks", title = "Restore 2 Mini Loaders", goal = { type = "restore_model", model = "mini_loader", count = 2 }, reward = { credits = 2000, components = 40 } },
	{ id = "e1_volume", era = 1, level = 9, client = "Scrap Market", title = "Restore 25 robots", goal = { type = "restore", count = 25 }, reward = { credits = 2500, research = 15 } },
	{ id = "e2_hydraulics", era = 2, level = 12, client = "Ironworks Ltd.", title = "Restore 2 Hydraulic Bots", goal = { type = "restore_model", model = "hydraulic_bot", count = 2 }, reward = { credits = 3500, components = 60 } },
	{ id = "e2_welders", era = 2, level = 14, client = "Bridgeworks", title = "Restore 2 Welding Bots", goal = { type = "restore_model", model = "welding_bot", count = 2 }, reward = { credits = 5000, research = 25 } },
	{ id = "e2_workforce", era = 2, level = 14, client = "Workshop Guild", title = "Employ 6 robots", goal = { type = "employ", count = 6 }, reward = { components = 120, research = 20 } },
	{ id = "e2_magnets", era = 2, level = 16, client = "Recycling Depot", title = "Restore 2 Magnet Bots", goal = { type = "restore_model", model = "magnet_bot", count = 2 }, reward = { credits = 8000, components = 100 } },
	{ id = "e2_titans", era = 2, level = 18, client = "Rivetville Docks", title = "Restore 2 Cargo Titans", goal = { type = "restore_model", model = "cargo_titan", count = 2 }, reward = { credits = 12000, research = 40 } },
	{ id = "e2_fabricators", era = 2, level = 20, client = "Ironworks Ltd.", title = "Restore 2 Industrial Fabricators", goal = { type = "restore_model", model = "industrial_fabricator", count = 2 }, reward = { credits = 18000, components = 200, research = 60 } },
}

return C
