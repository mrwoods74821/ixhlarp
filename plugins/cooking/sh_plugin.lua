local PLUGIN = PLUGIN

PLUGIN.name = "Cooking"
PLUGIN.author = "dayflare"
PLUGIN.description = "Immersive cooking system with gas-powered stoves and campfires."

-- Include sub-files
ix.util.Include("sh_items.lua")
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")

-- Recipes Database
PLUGIN.recipes = {
	{
		uniqueID = "headcrab_soup",
		name = "Headcrab Soup",
		description = "A warm, greasy broth with bits of boiled Headcrab floating in it.",
		model = "models/mosi/fallout4/props/food/squirrelsoup.mdl",
		cookTime = 6,
		station = "both",
		method = "pot",
		ingredients = {
			["headcrab_gland"] = 1,
			["headcrab_steak"] = 1,
			["cooking_bone"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "headcrab_stew",
		name = "Headcrab Stew",
		description = "A hearty, thick stew made of Headcrab meat, wild roots, and murky broth.",
		model = "models/mosi/fallout4/props/food/moleratstew.mdl",
		cookTime = 7,
		station = "both",
		method = "pot",
		ingredients = {
			["headcrab_gland"] = 1,
			["headcrab_steak"] = 1,
			["potato"] = 1,
			["carrot"] = 1,
			["cooking_bone"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "salad",
		name = "Salad",
		description = "A bowl of wilted greens and vegetables. Freshness is questionable.",
		model = "models/mosi/fnv/props/food/desertsalad.mdl",
		cookTime = 2,
		station = "both",
		method = "raw",
		ingredients = {
			["cabbage"] = 1,
			["zucchini"] = 1,
			["tomato"] = 1,
			["carrot"] = 1
		}
	},
	{
		uniqueID = "cat_soup",
		name = "Cat Soup",
		description = "A thin broth with pieces of cat meat and boiled dandelion greens.",
		model = "models/mosi/fallout4/props/food/iguanasoup.mdl",
		cookTime = 6,
		station = "both",
		method = "pot",
		ingredients = {
			["cat_meat"] = 1,
			["cooking_bone"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "vegetable_soup",
		name = "Vegetable Soup",
		description = "A nourishing, warm soup brewed from whatever vegetables could be scavenged.",
		model = "models/mosi/fallout4/props/food/vegetablesoup.mdl",
		cookTime = 5,
		station = "both",
		method = "pot",
		ingredients = {
			["tomato"] = 1,
			["carrot"] = 1,
			["potato"] = 1,
			["cooking_bone"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "noodles",
		name = "Noodles",
		description = "A cup of instant, warm noodles in a savory broth.",
		model = "models/mosi/fallout4/props/food/noodles.mdl",
		cookTime = 4,
		station = "stove",
		method = "pot",
		ingredients = {
			["cooking_flour"] = 1,
			["purified_water"] = 1,
			["egg_ration_box"] = 1
		}
	},
	{
		uniqueID = "sweet_roll",
		name = "Sweet Roll",
		description = "A beautifully sweet, glazed pastry roll. Let's hope nobody steals it.",
		model = "models/mosi/fnv/props/food/sweetroll.mdl",
		cookTime = 7,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["cooking_honey_mesquite"] = 1,
			["milk"] = 1
		}
	},
	{
		uniqueID = "sweet_pie",
		name = "Sweet Pie",
		description = "A delicious, sugar-dusted slice of fruit pie. A true luxury.",
		model = "models/mosi/fnv/props/food/pie.mdl",
		cookTime = 8,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["mutfruit"] = 2,
			["cooking_honey_mesquite"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "savory_pie",
		name = "Savory Pie",
		description = "A rich, flaky pie filled with a savory mystery meat and rich gravy.",
		model = "models/mosi/fnv/props/food/strangemeatpie.mdl",
		cookTime = 8,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 1,
			["headcrab_steak"] = 1,
			["cooking_yeast"] = 1,
			["potato"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "headcrab_skewer",
		name = "Headcrab Skewer",
		description = "A small Headcrab skewered on a stick and roasted over a fire.",
		model = "models/mosi/fallout4/props/food/squirrelonastick.mdl",
		cookTime = 3,
		station = "campfire",
		method = "grill",
		ingredients = {
			["headcrab_steak"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "cat_skewer",
		name = "Cat Skewer",
		description = "A tender, charred skewer of alley cat meat.",
		model = "models/mosi/fallout4/props/food/iguanaonastick.mdl",
		cookTime = 3,
		station = "campfire",
		method = "grill",
		ingredients = {
			["cat_meat"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "human_jerky",
		name = "Human Jerky",
		description = "A dried strip of questionable, stringy meat. You try not to think about the donor.",
		model = "models/mosi/fallout4/props/food/humanmeat.mdl",
		cookTime = 6,
		station = "campfire",
		method = "grill",
		ingredients = {
			["human_meat"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "human_bacon",
		name = "Human Bacon",
		description = "A strip of cured, highly fatty meat of extremely suspect origin.",
		model = "models/mosi/fallout4/props/food/humanmeat.mdl",
		cookTime = 3,
		station = "stove",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["human_meat"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "headcrab_crispy_bits",
		name = "Headcrab Crispy Bits",
		description = "Dehydrated, fried crunchy bits of Headcrab meat. Salty and crispy.",
		model = "models/mosi/fallout4/props/food/squirrelcrispybits.mdl",
		cookTime = 4,
		station = "stove",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["headcrab_steak"] = 1,
			["cooking_bone"] = 1,
			["cooking_flour"] = 1
		}
	},
	{
		uniqueID = "hot_dog",
		name = "Hot Dog",
		description = "A questionable sausage in a dry bun. Best not to ask what animal this was.",
		model = "models/mosi/fnv/props/food/wastelandhotdog.mdl",
		cookTime = 2,
		station = "both",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["headcrab_steak"] = 1,
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "alien_meat",
		name = "Fried Alien Meat",
		description = "A seared, fried slab of alien crustacean meat. Tough but nutritious.",
		model = "models/mosi/fallout4/props/food/mirelurkcake.mdl",
		cookTime = 3,
		station = "both",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["alien_meat"] = 1
		}
	},
	{
		uniqueID = "leach",
		name = "Fried Leach",
		description = "A crispy fried leach. Surprisingly palatable when cooked.",
		model = "models/mosi/fallout4/props/food/prawn.mdl",
		cookTime = 3,
		station = "both",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["leach"] = 1
		}
	},
	{
		uniqueID = "headcrab_steak",
		name = "Fried Headcrab Steak",
		description = "A thick, juicy cut of mutated Headcrab meat. Fried to perfection in a pan.",
		model = "models/mosi/fallout4/props/food/moleratsteak.mdl",
		cookTime = 4,
		station = "both",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["headcrab_steak"] = 1
		}
	},
	{
		uniqueID = "omelet",
		name = "Omelet",
		description = "A giant omelet made from local crustacean eggs. Light and buttery.",
		model = "models/mosi/fallout4/props/food/mirelurkomelette.mdl",
		cookTime = 2,
		station = "both",
		method = "frying_pan",
		requiresOil = true,
		ingredients = {
			["egg_ration_box"] = 1,
			["milk"] = 1
		}
	},
	{
		uniqueID = "baguette",
		name = "Baguette",
		description = "A long, crusty French baguette. Perfect for tearing and dipping.",
		model = "models/synapse/alyxports/bread01a.mdl",
		cookTime = 7,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "oval_bread",
		name = "Oval Bread",
		description = "A round, oval-shaped loaf of bread with a soft crust.",
		model = "models/synapse/alyxports/bread03a.mdl",
		cookTime = 7,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["milk"] = 1
		}
	},
	{
		uniqueID = "bread_loaf",
		name = "Bread Loaf",
		description = "A thick, hearty loaf of bread. Dense and filling.",
		model = "models/willardnetworks/food/bread_loaf.mdl",
		cookTime = 8,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["cooking_flour"] = 2,
			["cooking_yeast"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "souffle",
		name = "Souffle",
		description = "A baked, fluffy dessert egg dish. Rich, delicate, and deeply satisfying.",
		model = "models/mosi/fallout4/props/food/deathclawsouffle.mdl",
		cookTime = 6,
		station = "stove",
		method = "oven",
		requiresOil = true,
		ingredients = {
			["egg_ration_box"] = 1,
			["milk"] = 1,
			["cooking_flour"] = 1
		}
	},
	{
		uniqueID = "sandwich",
		name = "Sandwich",
		description = "A fresh sandwich made with soft bread, fresh greens, and sliced cold cuts.",
		model = "models/willardnetworks/food/sandwich.mdl",
		cookTime = 1,
		station = "both",
		method = "raw",
		ingredients = {
			["bread_loaf"] = 1,
			["cabbage"] = 1,
			["headcrab_steak"] = 1
		}
	}
}

function PLUGIN:GetRecipeOptimalTemp(recipe)
	if (recipe.optimalTemp) then return recipe.optimalTemp end
	local method = recipe.method or "pot"
	if (method == "frying_pan") then
		return 210
	elseif (method == "grill") then
		return 190
	elseif (method == "pot") then
		return 100
	elseif (method == "oven") then
		return 180
	end
	return 150
end

function PLUGIN:GetRecipePreferredTool(recipe)
	if (recipe.preferredTool) then return recipe.preferredTool end
	local method = recipe.method or "pot"
	if (method == "frying_pan" or method == "grill") then
		return "frying_pan"
	elseif (method == "pot") then
		return "cooking_pot"
	elseif (method == "oven") then
		return "flat_top_pan"
	end
	return nil
end

function PLUGIN:GetRecipeActionType(recipe)
	local method = recipe.method or "pot"
	if (method == "frying_pan" or method == "grill") then
		return "flip"
	elseif (method == "pot") then
		return "stir"
	elseif (method == "oven") then
		return "baste"
	end
	return nil
end
