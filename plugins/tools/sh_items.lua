local PLUGIN = PLUGIN

local tools = {
	{
		uniqueID = "grill",
		name = "Grill",
		description = "An old grill. Perfect for cooking up whatever you can scavenge.",
		model = "models/props_wasteland/prison_cellwindow002a.mdl",
		width = 1,
		height = 1,
		weight = 1.5,
	},
	{
		uniqueID = "matches",
		name = "Matches",
		description = "A small box of safety matches, essential for starting fires.",
		model = "models/hls/alyxports/matchbox_0.mdl",
		width = 1,
		height = 1,
		weight = 0.2,
	},
	{
		uniqueID = "lighter",
		name = "Lighter",
		description = "A small handheld lighter. Useful for starting fires.",
		model = "models/hls/alyxports/tabletop_lighter.mdl",
		width = 1,
		height = 1,
		weight = 0.2,
	},	
	{
		uniqueID = "flashlight",
		name = "Flashlight",
		description = "A handheld flashlight. Provides a beam of light to illuminate dark areas.",
		model = "models/hls/alyxports/flashlight.mdl",
		width = 1,
		height = 1,
		weight = 0.3,
	},
	{
		uniqueID = "coffee_maker",
		name = "Coffee Maker",
		description = "A compact, portable coffee maker. For brewing that much-needed morning coffee in the wasteland.",
		model = "models/hls/alyxports/coffee_maker.mdl",
		width = 1,
		height = 1,
		weight = 0.8,
	},
	{
		uniqueID = "wrench",
		name = "Wrench",
		description = "A sturdy adjustable wrench. Essential for mechanical repairs and plumbing work.",
		model = "models/mosi/fallout4/props/junk/adjustablewrench.mdl",
		width = 1,
		height = 1,
		weight = 0.5,
	},
	{
		uniqueID = "hammer",
		name = "Hammer",
		description = "A heavy claw hammer. Useful for construction, carpentry, or... other purposes.",
		model = "models/mosi/fallout4/props/junk/hammer03.mdl",
		width = 1,
		height = 1,
		weight = 0.5,
	},
	{
		uniqueID = "kettle",
		name = "Kettle",
		description = "A metal kettle for boiling water. A staple of any makeshift kitchen.",
		model = "models/synapse/alyxports/kettle_01.mdl",
		width = 1,
		height = 1,
		weight = 0.6,
	},
	{
		uniqueID = "frying_pan",
		name = "Frying Pan",
		description = "A well-worn cast iron frying pan. Perfect for frying up whatever meat you can find.",
		model = "models/synapse/alyxports/pan_1.mdl",
		width = 1,
		height = 1,
		weight = 0.8,
	},
	{
		uniqueID = "cooking_pot",
		name = "Cooking Pot",
		description = "A large metal cooking pot with a lid. Ideal for soups, stews, and boiling water.",
		model = "models/synapse/alyxports/pan_2.mdl",
		width = 1,
		height = 1,
		weight = 0.8,
	},
	{
		uniqueID = "flat_top_pan",
		name = "Flat-Top Pan",
		description = "A flat griddle pan. Great for making pancakes, toast, or grilling sandwiches.",
		model = "models/synapse/alyxports/pan_3.mdl",
		width = 1,
		height = 1,
		weight = 0.7,
	},
	{
		uniqueID = "screwdriver",
		name = "Screwdriver",
		description = "A standard Phillips head screwdriver. Useful for electronics and general repairs.",
		model = "models/synapse/alyxports/screwdriver_1.mdl",
		width = 1,
		height = 1,
		weight = 0.3,
	},
	{
		uniqueID = "bottle_opener",
		name = "Bottle Opener",
		description = "A simple metal bottle opener. Because even in the apocalypse, you deserve a cold drink.",
		model = "models/synapse/misc_props/synapse_misc_bottleopener.mdl",
		width = 1,
		height = 1,
		weight = 0.1,
	},
	{
		uniqueID = "chompski_bottle_opener",
		name = "Chompski Bottle Opener",
		description = "A novelty bottle opener shaped like a garden gnome. A collector's item from before the war.",
		model = "models/synapse/misc_props/synapse_misc_gnome.mdl",
		width = 1,
		height = 1,
		weight = 0.3,
	},
	{
		uniqueID = "pen_case",
		name = "Pen Case",
		description = "A sleek leather pen case. For keeping your writing instruments organized and protected.",
		model = "models/synapse/props/writing/pen_case.mdl",
		width = 1,
		height = 1,
		weight = 0.3,
	},
	{
		uniqueID = "pen",
		name = "Pen",
		description = "A ballpoint pen. Surprisingly hard to come by these days. Useful for writing notes and forms.",
		model = "models/synapse/props/writing/pen.mdl",
		width = 1,
		height = 1,
		weight = 0.1,
	}
}

for _, data in ipairs(tools) do
	local itemTable = ix.item.Register(data.uniqueID, "base_tools", false, nil, true)
	if (itemTable) then
		itemTable.name = data.name
		itemTable.description = data.description
		itemTable.model = data.model
		itemTable.width = data.width or 1
		itemTable.height = data.height or 1
		itemTable.weight = data.weight or 0.5
		itemTable.category = "Tools"

		if (data.modelScale) then
			itemTable.modelScale = data.modelScale
		end

		if (data.OnEntityCreated) then
			itemTable.OnEntityCreated = data.OnEntityCreated
		end
	end
end