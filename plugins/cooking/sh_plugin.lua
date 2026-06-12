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
		uniqueID = "rat_soup",
		name = "Rat Soup",
		description = "A warm, greasy broth with bits of boiled rat floating in it.",
		model = "models/mosi/fallout4/props/food/squirrelsoup.mdl",
		cookTime = 20,
		station = "both", -- stove, campfire, or both
		ingredients = {
			["rat_steak"] = 1,
			["cooking_bone"] = 1,
			["dirty_water"] = 1
		}
	},
	{
		uniqueID = "rat_stew",
		name = "Rat Stew",
		description = "A hearty, thick stew made of rat meat, wild roots, and murky broth.",
		model = "models/mosi/fallout4/props/food/moleratstew.mdl",
		cookTime = 30,
		station = "both",
		ingredients = {
			["rat_steak"] = 1,
			["potato"] = 1,
			["carrot"] = 1
		}
	},
	{
		uniqueID = "cat_soup",
		name = "Cat Soup",
		description = "A thin broth with pieces of cat meat and boiled dandelion greens.",
		model = "models/mosi/fallout4/props/food/iguanasoup.mdl",
		cookTime = 25,
		station = "both",
		ingredients = {
			["cat_skewer"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "vegetable_soup",
		name = "Vegetable Soup",
		description = "A nourishing, warm soup brewed from whatever vegetables could be scavenged.",
		model = "models/mosi/fallout4/props/food/vegetablesoup.mdl",
		cookTime = 20,
		station = "both",
		ingredients = {
			["tomato"] = 1,
			["carrot"] = 1,
			["potato"] = 1
		}
	},
	{
		uniqueID = "noodles",
		name = "Noodles",
		description = "A cup of instant, warm noodles in a savory broth.",
		model = "models/mosi/fallout4/props/food/noodles.mdl",
		cookTime = 15,
		station = "both",
		ingredients = {
			["cooking_flour"] = 1,
			["purified_water"] = 1
		}
	},
	{
		uniqueID = "sweet_roll",
		name = "Sweet Roll",
		description = "A beautifully sweet, glazed pastry roll. Let's hope nobody steals it.",
		model = "models/mosi/fnv/props/food/sweetroll.mdl",
		cookTime = 30,
		station = "stove", -- Stove only (requires oven)
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["cooking_honey_mesquite"] = 1
		}
	},
	{
		uniqueID = "sweet_pie",
		name = "Sweet Pie",
		description = "A delicious, sugar-dusted slice of fruit pie. A true luxury.",
		model = "models/mosi/fnv/props/food/pie.mdl",
		cookTime = 40,
		station = "stove", -- Stove only
		ingredients = {
			["cooking_flour"] = 1,
			["cooking_yeast"] = 1,
			["mutfruit"] = 2
		}
	},
	{
		uniqueID = "savory_pie",
		name = "Savory Pie",
		description = "A rich, flaky pie filled with a savory mystery meat and rich gravy.",
		model = "models/mosi/fnv/props/food/strangemeatpie.mdl",
		cookTime = 40,
		station = "stove", -- Stove only
		ingredients = {
			["cooking_flour"] = 1,
			["rat_steak"] = 1,
			["cooking_yeast"] = 1
		}
	},
	{
		uniqueID = "rat_skewer",
		name = "Rat Skewer",
		description = "A small rat skewered on a stick and roasted over a fire.",
		model = "models/mosi/fallout4/props/food/squirrelonastick.mdl",
		cookTime = 10,
		station = "both",
		ingredients = {
			["rat_steak"] = 1
		}
	},
	{
		uniqueID = "cat_skewer",
		name = "Cat Skewer",
		description = "A tender, charred skewer of alley cat meat.",
		model = "models/mosi/fallout4/props/food/iguanaonastick.mdl",
		cookTime = 10,
		station = "both",
		ingredients = {
			["rat_steak"] = 1, -- fallback/placeholder raw ingredient
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "human_jerky",
		name = "Human Jerky",
		description = "A dried strip of questionable, stringy meat. You try not to think about the donor.",
		model = "models/mosi/fallout4/props/food/humanmeat.mdl",
		cookTime = 25,
		station = "campfire",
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
		cookTime = 30,
		station = "stove",
		ingredients = {
			["human_meat"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "rat_crispy_bits",
		name = "Rat Crispy Bits",
		description = "Dehydrated, fried crunchy bits of rat meat. Salty and crispy.",
		model = "models/mosi/fallout4/props/food/squirrelcrispybits.mdl",
		cookTime = 15,
		station = "campfire",
		ingredients = {
			["rat_steak"] = 1,
			["cooking_bone"] = 1
		}
	},
	{
		uniqueID = "human_meat_pie",
		name = "Human Meat Pie",
		description = "A rich, flaky pie filled with savory human meat and rich gravy.",
		model = "models/mosi/fnv/props/food/strangemeatpie.mdl",
		cookTime = 40,
		station = "stove",
		ingredients = {
			["cooking_flour"] = 1,
			["human_meat"] = 1,
			["cooking_yeast"] = 1
		}
	},
	{
		uniqueID = "hot_dog",
		name = "Hot Dog",
		description = "A questionable sausage in a dry bun. Best not to ask what animal this was.",
		model = "models/mosi/fnv/props/food/wastelandhotdog.mdl",
		cookTime = 15,
		station = "both",
		ingredients = {
			["rat_steak"] = 1,
			["cooking_flour"] = 1
		}
	},
	{
		uniqueID = "alien_meat",
		name = "Grilled Alien Meat",
		description = "A seared, grilled slab of alien crustacean meat. Tough but nutritious.",
		model = "models/mosi/fallout4/props/food/mirelurkcake.mdl",
		cookTime = 25,
		station = "both",
		ingredients = {
			["alien_meat"] = 1
		}
	},
	{
		uniqueID = "leach",
		name = "Grilled Leach",
		description = "A charred, crispy leach. Surprisingly palatable when cooked.",
		model = "models/mosi/fallout4/props/food/prawn.mdl",
		cookTime = 15,
		station = "both",
		ingredients = {
			["leach"] = 1
		}
	},
	{
		uniqueID = "rat_steak",
		name = "Cooked Rat Steak",
		description = "A thick, juicy cut of mutated rat meat. Cooked to perfection over an open flame.",
		model = "models/mosi/fallout4/props/food/moleratsteak.mdl",
		cookTime = 20,
		station = "both",
		ingredients = {
			["rat_steak"] = 1
		}
	},
	{
		uniqueID = "omelet",
		name = "Omelet",
		description = "A giant omelet made from local crustacean eggs. Light and buttery.",
		model = "models/mosi/fallout4/props/food/mirelurkomelette.mdl",
		cookTime = 15,
		station = "both",
		ingredients = {
			["chicken_egg"] = 1,
			["milk"] = 1
		}
	}
}
