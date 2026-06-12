local eatSounds = {
	"needs/hunger_eat_01.wav",
	"needs/hunger_eat_02.wav",
	"needs/hunger_eat_03.wav",
	"needs/hunger_eat_04.wav",
	"needs/hunger_eat_05.wav"
}

local drinkSounds = {
	"needs/thrist_drink_01.wav",
	"needs/thrist_drink_02.wav",
	"needs/thrist_drink_03.wav",
	"needs/thrist_drink_04.wav",
	"needs/thrist_drink_05.wav"
}

-- Helper function to generate Consume action
local function CreateConsumeFunction(isDrink)
	return {
		name = isDrink and "Drink" or "Eat",
		tip = isDrink and "Drink this beverage." or "Eat this food.",
		icon = isDrink and "icon16/cup.png" or "icon16/apple.png",
		OnRun = function(item)
			local client = item.player
			local char = client:GetCharacter()
			if (!char) then return false end

			local useSound = item.useSound
			if (istable(useSound)) then
				useSound = useSound[math.random(1, #useSound)]
			end
			if (useSound) then
				client:EmitSound(useSound, 60, 100)
			end

			local hungerRestore = item.hungerRestore or 0
			local thirstRestore = item.thirstRestore or 0
			local sleepRestore = item.sleepRestore or 0

			if (item.isLiquid and item:GetCondition() <= 0) then
				hungerRestore = 5
				thirstRestore = -5
				sleepRestore = -5
			end

			if (hungerRestore != 0) then
				local current = char:GetHunger() or 100
				char:SetHunger(math.Clamp(current + hungerRestore, 0, 100))
			end

			if (thirstRestore != 0) then
				local current = char:GetThirst() or 100
				char:SetThirst(math.Clamp(current + thirstRestore, 0, 100))
			end

			if (sleepRestore != 0) then
				local current = char:GetSleep() or 100
				char:SetSleep(math.Clamp(current + sleepRestore, 0, 100))
			end

			if (item.OnConsumed) then
				item:OnConsumed(client)
			end

			return true
		end,
		OnCanRun = function(item)
			local client = item.player
			return !IsValid(item.entity) and IsValid(client)
		end
	}
end

local consumables = {
	-- DRINKS
	["coga_soda"] = {
		name = "Coga Soda",
		description = "A can of sweet, bubbly caramel-flavored Coga soda. Surprisingly refreshing, though very sugary.",
		model = "models/hls/can_1.mdl",
		skin = 0,
		isDrink = true,
		thirstRestore = 15,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["lemon_lime_soda"] = {
		name = "Lemon Lime Soda",
		description = "A can of fizzy lemon-lime soda. Sweet and citrusy.",
		model = "models/hls/can_1.mdl",
		skin = 1,
		isDrink = true,
		thirstRestore = 15,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["orange_soda"] = {
		name = "Orange Soda",
		description = "A sweet, carbonated orange soda. Very sugary.",
		model = "models/hls/can_1.mdl",
		skin = 2,
		isDrink = true,
		thirstRestore = 15,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["beer"] = {
		name = "Beer",
		description = "A brown bottle of local lager. Best enjoyed cold. Dehydrates you slightly but calms the nerves.",
		model = "models/hls/alyxports/beer_bottle_1.mdl",
		isDrink = true,
		thirstRestore = 10,
		hungerRestore = 3,
		sleepRestore = -8,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["breens_water"] = {
		name = "Breen's Water",
		description = "A canned beverage of purified water, brought to you by the Consul. They put something in it... to make you forget.",
		model = "models/hls/alyxports/popcan01a_hls.mdl",
		skin = 0,
		isDrink = true,
		thirstRestore = 30,
		sleepRestore = -5,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["breens_strawberry_water"] = {
		name = "Breen's Strawberry Water",
		description = "A strawberry-flavored version of the Consul's canned water. Don't think about the memory loss.",
		model = "models/hls/alyxports/popcan01a_hls.mdl",
		skin = 1,
		isDrink = true,
		thirstRestore = 40,
		sleepRestore = -5,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["breens_sparkling_water"] = {
		name = "Breen's Sparkling Water",
		description = "A sparkling, carbonated edition of the Consul's canned water. Carbonation hides the chemical taste.",
		model = "models/hls/alyxports/popcan01a_hls.mdl",
		skin = 2,
		isDrink = true,
		thirstRestore = 40,
		sleepRestore = -5,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["dirty_water"] = {
		name = "Dirty Water",
		description = "A cloudy, suspect container of unpurified water. Drink at your own risk.",
		model = "models/mosi/fallout4/props/drink/dirtywater.mdl",
		isDrink = true,
		thirstRestore = 10,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["lemonade"] = {
		name = "Lemonade",
		description = "A bottle of sweet and sour lemonade. Made from reconstituted juices.",
		model = "models/mosi/fallout4/props/drink/lemonade.mdl",
		isDrink = true,
		thirstRestore = 20,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["milk"] = {
		name = "Milk",
		description = "A glass bottle of whole milk. Surprisingly rich and creamy.",
		model = "models/mosi/fallout4/props/drink/milkbottle.mdl",
		isDrink = true,
		thirstRestore = 15,
		hungerRestore = 8,
		sleepRestore = -10,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["purified_water"] = {
		name = "Purified Water",
		description = "A standard bottle of clean, purified drinking water.",
		model = "models/mosi/fallout4/props/drink/water.mdl",
		isDrink = true,
		thirstRestore = 40,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["water_ration_bar"] = {
		name = "Water Flavored Ration Bar",
		description = "A synthetic, gelatinous ration bar designed to hydrate the body. Tastes like stale rain.",
		model = "models/hls/alyxports/ration_bar.mdl",
		skin = 0,
		isDrink = true,
		thirstRestore = 15,
		hungerRestore = 10,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["milk_ration_bar"] = {
		name = "Milk Flavored Ration Bar",
		description = "A chalky ration bar designed to emulate milk. Highly concentrated nutrients.",
		model = "models/hls/alyxports/ration_bar.mdl",
		skin = 1,
		isDrink = true,
		thirstRestore = 12,
		hungerRestore = 15,
		sleepRestore = -3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["citrus_ration_bar"] = {
		name = "Citrus Flavored Ration Bar",
		description = "A tangy, yellowish ration bar meant to combat scurvy. Has a strong chemical citrus kick.",
		model = "models/hls/alyxports/ration_bar.mdl",
		skin = 2,
		isDrink = true,
		thirstRestore = 15,
		hungerRestore = 12,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["wine_ration_bar"] = {
		name = "Wine Flavored Ration Bar",
		description = "A purple, semi-sweet ration bar that tastes vaguely of fermented grapes.",
		model = "models/hls/alyxports/ration_bar.mdl",
		skin = 3,
		isDrink = true,
		thirstRestore = 8,
		hungerRestore = 12,
		sleepRestore = -8,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["vanilla_ration_bar"] = {
		name = "Vanilla Flavored Ration Bar",
		description = "A standard-issue, off-white ration bar with a faint aroma of synthetic vanilla.",
		model = "models/hls/alyxports/ration_bar.mdl",
		skin = 4,
		isDrink = true,
		thirstRestore = 12,
		hungerRestore = 15,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["red_wine"] = {
		name = "Red Wine",
		description = "A fine bottle of dry red wine. Tastes of dark grapes and oak. Dehydrating, but relaxes the mind.",
		model = "models/willardnetworks/food/red_wine.mdl",
		isDrink = true,
		thirstRestore = 8,
		hungerRestore = 3,
		sleepRestore = -10,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["whiskey"] = {
		name = "Whiskey",
		description = "A strong bottle of amber whiskey. Burns the throat and warms the chest.",
		model = "models/willardnetworks/food/whiskey.mdl",
		isDrink = true,
		thirstRestore = 5,
		hungerRestore = 1,
		sleepRestore = -15,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["vodka"] = {
		name = "Vodka",
		description = "A bottle of clear, high-proof vodka. Raw and powerful.",
		model = "models/willardnetworks/food/vodka.mdl",
		isDrink = true,
		thirstRestore = 3,
		hungerRestore = 1,
		sleepRestore = -20,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["white_wine"] = {
		name = "White Wine",
		description = "A bottle of chilled white wine. Crisp, light, and slightly sweet.",
		model = "models/willardnetworks/food/white_wine.mdl",
		isDrink = true,
		thirstRestore = 8,
		hungerRestore = 3,
		sleepRestore = -10,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["bourbon"] = {
		name = "Bourbon",
		description = "A bottle of rich bourbon whiskey. Deep, sweet, and smoky notes.",
		model = "models/willardnetworks/food/bourbon.mdl",
		isDrink = true,
		thirstRestore = 5,
		hungerRestore = 1,
		sleepRestore = -15,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},

	-- FOOD
	["canned_tuna"] = {
		name = "Canned Tuna",
		description = "A flat metal can containing tuna in oil. High in protein.",
		model = "models/hls/alyxports/can_square.mdl",
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["crackers"] = {
		name = "Crackers",
		description = "A cardboard box of dry, salted crackers.",
		model = "models/hls/alyxports/crackers_box.mdl",
		hungerRestore = 6,
		thirstRestore = -12,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["egg_ration_box"] = {
		name = "Egg Flavored Ration Box",
		description = "A cardboard ration box filled with powdered, egg-flavored paste.",
		model = "models/hls/alyxports/ration_box.mdl",
		skin = 0,
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["tuna_ration_box"] = {
		name = "Tuna Flavored Ration Box",
		description = "A cardboard ration box containing synthetic, fishy protein.",
		model = "models/hls/alyxports/ration_box.mdl",
		skin = 1,
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["poultry_ration_box"] = {
		name = "Poultry Flavored Ration Box",
		description = "A cardboard ration box holding poultry-flavored protein blocks.",
		model = "models/hls/alyxports/ration_box.mdl",
		skin = 2,
		hungerRestore = 18,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["beef_ration_box"] = {
		name = "Beef Flavored Ration Box",
		description = "A cardboard ration box with dense, beefy-flavored nutrient blocks.",
		model = "models/hls/alyxports/ration_box.mdl",
		skin = 3,
		hungerRestore = 20,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["salmon_ration_box"] = {
		name = "Salmon Flavored Ration Box",
		description = "A cardboard ration box containing salmon-flavored nutrient paste.",
		model = "models/hls/alyxports/ration_box.mdl",
		skin = 4,
		hungerRestore = 18,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["cheap_spam"] = {
		name = "Cheap Spam",
		description = "A generic can of mystery meat. High in sodium and fat, low in dignity.",
		model = "models/hls/alyxports/spam_3.mdl",
		skin = 0,
		hungerRestore = 25,
		thirstRestore = -10,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["well_off_spam"] = {
		name = "Well-Off Spam",
		description = "A slightly better quality spam, containing actual pork and ham.",
		model = "models/hls/alyxports/spam_3.mdl",
		skin = 1,
		hungerRestore = 35,
		thirstRestore = -8,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["organic_spam"] = {
		name = "Organic Spam",
		description = "The finest canned ham available. Pure, organic, and surprisingly tender.",
		model = "models/hls/alyxports/spam_3.mdl",
		skin = 2,
		hungerRestore = 45,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["omelet_slices"] = {
		name = "Omelet Slices",
		description = "Slices of a massive, fluffy omelet seasoned with wild herbs.",
		model = "models/mosi/fallout4/props/food/deathclawomelette.mdl",
		hungerRestore = 20,
		thirstRestore = -2,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["souffle"] = {
		name = "Souffle",
		description = "A baked, fluffy dessert egg dish. Rich, delicate, and deeply satisfying.",
		model = "models/mosi/fallout4/props/food/deathclawsouffle.mdl",
		hungerRestore = 25,
		thirstRestore = -2,
		sleepRestore = 3,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["gourd"] = {
		name = "Gourd",
		description = "A large, thick-skinned green vegetable. Very watery and tough to chew.",
		model = "models/mosi/fallout4/props/food/gourd.mdl",
		hungerRestore = 10,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["human_jerky"] = {
		name = "Human Jerky",
		description = "A dried strip of questionable, stringy meat. You try not to think about the donor.",
		model = "models/mosi/fallout4/props/food/humanmeat.mdl",
		skin = 0,
		hungerRestore = 12,
		thirstRestore = -12,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["human_bacon"] = {
		name = "Human Bacon",
		description = "A strip of cured, highly fatty meat of extremely suspect origin.",
		model = "models/mosi/fallout4/props/food/humanmeat.mdl",
		skin = 1,
		hungerRestore = 15,
		thirstRestore = -10,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["human_meat"] = {
		name = "Human Meat",
		description = "A strip of suspiciously fresh, raw meat. The texture is chewy and stringy, and the taste is metallic and bloody.",
		model = "models/mosi/fnv/props/food/humanflesh.mdl",
		hungerRestore = 20,
		thirstRestore = -10,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["headcrab_skewer"] = {
		name = "Headcrab Skewer",
		description = "A small Headcrab skewered on a stick and roasted over a fire.",
		model = "models/mosi/fallout4/props/food/squirrelonastick.mdl",
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["headcrab_soup"] = {
		name = "Headcrab Soup",
		description = "A warm, greasy broth with bits of boiled Headcrab floating in it.",
		model = "models/mosi/fallout4/props/food/squirrelsoup.mdl",
		hungerRestore = 20,
		thirstRestore = 12,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["headcrab_steak"] = {
		name = "Headcrab Steak",
		description = "A thick, juicy cut of mutated Headcrab meat. Chewy but filling.",
		model = "models/mosi/fallout4/props/food/moleratsteak.mdl",
		hungerRestore = 25,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["headcrab_stew"] = {
		name = "Headcrab Stew",
		description = "A hearty, thick stew made of Headcrab meat, wild roots, and murky broth.",
		model = "models/mosi/fallout4/props/food/moleratstew.mdl",
		hungerRestore = 25,
		thirstRestore = 15,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["headcrab_crispy_bits"] = {
		name = "Headcrab Crispy Bits",
		description = "Dehydrated, fried crunchy bits of Headcrab meat. Salty and crispy.",
		model = "models/mosi/fallout4/props/food/squirrelcrispybits.mdl",
		hungerRestore = 8,
		thirstRestore = -8,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["mutfruit"] = {
		name = "Mutfruit",
		description = "A dark, wrinkled, sweet fruit. Provides a decent burst of vitamins and moisture.",
		model = "models/mosi/fallout4/props/food/mutfruit.mdl",
		hungerRestore = 6,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["noodles"] = {
		name = "Noodles",
		description = "A cup of instant, warm noodles in a savory broth.",
		model = "models/mosi/fallout4/props/food/noodles.mdl",
		hungerRestore = 18,
		thirstRestore = 8,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["leach"] = {
		name = "Leach",
		description = "A raw, slimy leach. Rubber-like texture and a metallic, bloody taste.",
		model = "models/mosi/fallout4/props/food/prawn.mdl",
		hungerRestore = 10,
		thirstRestore = 2,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["omelet"] = {
		name = "Omelet",
		description = "A giant omelet made from local crustacean eggs. Light and buttery.",
		model = "models/mosi/fallout4/props/food/mirelurkomelette.mdl",
		hungerRestore = 22,
		thirstRestore = -2,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["cat_meat"] = {
		name = "Cat Meat",
		description = "A raw, bloody chunk of alley cat meat. Tough and chewy.",
		model = "models/mosi/fnv/props/food/doggietreat.mdl",
		hungerRestore = 20,
		thirstRestore = -7,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["cat_skewer"] = {
		name = "Cat Skewer",
		description = "A tender, charred skewer of alley cat meat.",
		model = "models/mosi/fallout4/props/food/iguanaonastick.mdl",
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["cat_soup"] = {
		name = "Cat Soup",
		description = "A thin broth with pieces of cat meat and boiled dandelion greens.",
		model = "models/mosi/fallout4/props/food/iguanasoup.mdl",
		hungerRestore = 20,
		thirstRestore = 12,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["tarberry"] = {
		name = "Tarberry",
		description = "A bitter, cranberry-like water-grown berry. Very tart.",
		model = "models/mosi/fallout4/props/food/tarberry.mdl",
		hungerRestore = 4,
		thirstRestore = 4,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["tomato"] = {
		name = "Tomato",
		description = "A thick, skin-bruised tomato. Juicy but a bit dirty.",
		model = "models/mosi/fallout4/props/food/tato.mdl",
		hungerRestore = 6,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["vegetable_soup"] = {
		name = "Vegetable Soup",
		description = "A nourishing, warm soup brewed from whatever vegetables could be scavenged.",
		model = "models/mosi/fallout4/props/food/vegetablesoup.mdl",
		hungerRestore = 20,
		thirstRestore = 18,
		useSound = "npc/barnacle/barnacle_gulp2.wav"
	},
	["savory_pie"] = {
		name = "Savory Pie",
		description = "A rich, flaky pie filled with a savory, highly mystery meat and rich gravy.",
		model = "models/mosi/fnv/props/food/strangemeatpie.mdl",
		hungerRestore = 25,
		thirstRestore = -6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["sweet_pie"] = {
		name = "Sweet Pie",
		description = "A delicious, sugar-dusted slice of fruit pie. A true luxury.",
		model = "models/mosi/fnv/props/food/pie.mdl",
		hungerRestore = 20,
		thirstRestore = -4,
		sleepRestore = 5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["sweet_roll"] = {
		name = "Sweet Roll",
		description = "A beautifully sweet, glazed pastry roll. Let's hope nobody steals it.",
		model = "models/mosi/fnv/props/food/sweetroll.mdl",
		hungerRestore = 18,
		thirstRestore = -4,
		sleepRestore = 4,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["hot_dog"] = {
		name = "Hot Dog",
		description = "A questionable sausage in a dry bun. Best not to ask what animal this was.",
		model = "models/mosi/fnv/props/food/wastelandhotdog.mdl",
		hungerRestore = 10,
		thirstRestore = -6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["apple"] = {
		name = "Apple",
		description = "A crisp, fresh-looking apple. Sweet and juicy.",
		model = "models/mosi/fnv/props/food/crops/apple01.mdl",
		hungerRestore = 6,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["carrot"] = {
		name = "Carrot",
		description = "An orange, earthy carrot. Crisp and high in vitamins.",
		model = "models/mosi/fnv/props/food/crops/carrot.mdl",
		hungerRestore = 5,
		thirstRestore = 4,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["jalapeno"] = {
		name = "Jalapeno",
		description = "A small, fiery green pepper. Packs a massive, burning spicy kick!",
		model = "models/mosi/fnv/props/food/crops/jalapeno.mdl",
		hungerRestore = 2,
		thirstRestore = -8,
		sleepRestore = 2,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["pear"] = {
		name = "Pear",
		description = "A sweet, soft pear. Very moist and delicious.",
		model = "models/mosi/fnv/props/food/crops/pear.mdl",
		hungerRestore = 6,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["potato"] = {
		name = "Potato",
		description = "A raw, dirty potato. Very starchy and hard, but highly nutritious.",
		model = "models/mosi/fnv/props/food/crops/potato.mdl",
		hungerRestore = 6,
		thirstRestore = -2,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["orange"] = {
		name = "Orange",
		description = "A sweet, juicy orange. Provides excellent hydration and a burst of Vitamin C.",
		model = "models/willardnetworks/food/orange.mdl",
		hungerRestore = 6,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["pineapple"] = {
		name = "Pineapple",
		description = "A whole, spiky pineapple. Extremely sweet, tangy, and refreshing.",
		model = "models/willardnetworks/food/pineapple.mdl",
		hungerRestore = 10,
		thirstRestore = 8,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["watermelon"] = {
		name = "Watermelon",
		description = "A fresh, juicy slice of red watermelon. Perfect for hydration.",
		model = "models/hlvr/food/watermelon01.mdl",
		hungerRestore = 6,
		thirstRestore = 20,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["sandwich"] = {
		name = "Sandwich",
		description = "A fresh sandwich made with soft bread, fresh greens, and sliced cold cuts. Highly filling.",
		model = "models/willardnetworks/food/sandwich.mdl",
		hungerRestore = 22,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["alien_meat"] = {
		name = "Alien Meat",
		description = "A dense, roasted cake of raw crustacean and alien tissues. Hard to chew, but very nutritious.",
		model = "models/mosi/fallout4/props/food/mirelurkcake.mdl",
		hungerRestore = 25,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["rotten_food"] = {
		name = "Rotten Food",
		description = "A foul, decaying piece of food. Consuming this will make you extremely sick.",
		model = "models/synapse/misc_props/synapse_misc_rotten_apple.mdl",
		hungerRestore = 2,
		thirstRestore = -5,
		sleepRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["baguette"] = {
		name = "Baguette",
		description = "A long, crusty French baguette. Perfect for tearing and dipping.",
		model = "models/synapse/alyxports/bread01a.mdl",
		hungerRestore = 15,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["oval_bread"] = {
		name = "Oval Bread",
		description = "A round, oval-shaped loaf of bread with a soft crust.",
		model = "models/synapse/alyxports/bread03a.mdl",
		hungerRestore = 12,
		thirstRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["bread_loaf"] = {
		name = "Bread Loaf",
		description = "A thick, hearty loaf of bread. Dense and filling.",
		model = "models/willardnetworks/food/bread_loaf.mdl",
		hungerRestore = 18,
		thirstRestore = -6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["toast_bread"] = {
		name = "Toast Bread",
		description = "A pre-sliced loaf of white bread. Ideal for toasting or sandwiches.",
		model = "models/willardnetworks/food/wn_food_loaf.mdl",
		hungerRestore = 10,
		thirstRestore = -8,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["cabbage"] = {
		name = "Cabbage",
		description = "A dense, leafy head of cabbage. Sturdy and slightly bitter, but nutritious.",
		model = "models/hlvr/food/cabbage01a.mdl",
		hungerRestore = 8,
		thirstRestore = 4,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["zucchini"] = {
		name = "Zucchini",
		description = "A long, dark green zucchini. Soft and watery when cooked, crisp when raw.",
		model = "models/hlvr/food/zucchini01a.mdl",
		hungerRestore = 6,
		thirstRestore = 3,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["biscuits"] = {
		name = "Biscuits",
		description = "A box of dry, crumbly biscuits. Long shelf life, but not very satisfying.",
		model = "models/hlvr/food/biscuits_box_1.mdl",
		hungerRestore = 8,
		thirstRestore = -10,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["salad"] = {
		name = "Salad",
		description = "A bowl of wilted greens and vegetables. Freshness is questionable.",
		model = "models/mosi/fnv/props/food/desertsalad.mdl",
		hungerRestore = 12,
		thirstRestore = 6,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	},
	["headcrab_gland"] = {
		name = "Headcrab Gland",
		description = "A raw, slimy gland extracted from a headcrab. Pungent and rubbery. Only the truly desperate would eat this.",
		model = "models/hlvr/food/headcrab_gland.mdl",
		hungerRestore = 10,
		thirstRestore = -5,
		sleepRestore = -5,
		useSound = "npc/barnacle/barnacle_crunch2.wav"
	}
}

local rotDurations = {
	["leach"] = 1800, -- 30 minutes (raw leach)

	-- Fast Rotting (1.5 hours)
	["headcrab_skewer"] = 5400,
	["headcrab_steak"] = 5400,
	["cat_skewer"] = 5400,
	["hot_dog"] = 5400,
	["sandwich"] = 5400,
	["alien_meat"] = 5400,
	["noodles"] = 5400, -- Prepared noodles
	["salad"] = 5400, -- Fresh greens wilt quickly
	["headcrab_gland"] = 5400, -- Raw organ meat

	-- Medium-Fast Rotting (2 hours)
	["milk"] = 7200, -- Milk spoils fairly quickly
	["headcrab_soup"] = 7200,
	["headcrab_stew"] = 7200,
	["cat_soup"] = 7200,
	["vegetable_soup"] = 7200,

	-- Medium Rotting (2.5 hours)
	["omelet_slices"] = 9000,
	["souffle"] = 9000,
	["omelet"] = 9000,
	["savory_pie"] = 9000,
	["sweet_pie"] = 9000,
	["sweet_roll"] = 9000,

	-- Medium-Slow Rotting (3 hours)
	["gourd"] = 10800,
	["mutfruit"] = 10800,
	["tarberry"] = 10800,
	["tomato"] = 10800,
	["apple"] = 10800,
	["carrot"] = 10800,
	["jalapeno"] = 10800,
	["pear"] = 10800,
	["potato"] = 10800,
	["orange"] = 10800,
	["pineapple"] = 10800,
	["watermelon"] = 10800,
	["cabbage"] = 10800,
	["zucchini"] = 10800,

	-- Slow Rotting (12 hours / 24 hours)
	["human_bacon"] = 43200, -- Cured bacon (12h)
	["headcrab_crispy_bits"] = 43200, -- Fried bits (12h)
	["human_jerky"] = 86400, -- Salted/Dried Jerky (24h)

	-- Bread items (medium-fast, 1.5h)
	["baguette"] = 5400,
	["oval_bread"] = 5400,
	["bread_loaf"] = 5400,
	["toast_bread"] = 5400,
}

-- Programmatically register all survival items
local liquids = {
	["headcrab_soup"] = true,
	["headcrab_stew"] = true,
	["cat_soup"] = true,
	["vegetable_soup"] = true,
	["noodles"] = true
}

local meatItems = {
	["leach"] = {defaultRaw = true},
	["headcrab_steak"] = {defaultRaw = true},
	["human_bacon"] = {defaultRaw = false},
	["human_jerky"] = {defaultRaw = false},
	["human_meat"] = {defaultRaw = true},
	["headcrab_crispy_bits"] = {defaultRaw = false},
	["headcrab_skewer"] = {defaultRaw = false},
	["cat_skewer"] = {defaultRaw = false},
	["alien_meat"] = {defaultRaw = true},
	["cat_meat"] = {defaultRaw = true},
	["headcrab_gland"] = {defaultRaw = true},
}

for uniqueID, data in pairs(consumables) do
	local itemTable = ix.item.Register(uniqueID, "base_consumable", false, nil, true)
	if (itemTable) then
		if (rotDurations[uniqueID]) then
			itemTable.rotDuration = rotDurations[uniqueID]
		end

		itemTable.isLiquid = (data.isDrink or liquids[uniqueID]) and true or false

		local meatData = meatItems[uniqueID]
		if (meatData) then
			itemTable.isMeat = true
			itemTable.defaultRaw = meatData.defaultRaw
		end

		itemTable.name = data.name
		itemTable.description = data.description
		itemTable.model = data.model
		itemTable.width = 1
		itemTable.height = 1
		itemTable.skin = data.skin or 0
		itemTable.category = data.isDrink and "Drinks" or "Food"
		itemTable.hungerRestore = data.hungerRestore or 0
		itemTable.thirstRestore = data.thirstRestore or 0
		itemTable.sleepRestore = data.sleepRestore or 0
		itemTable.useSound = data.isDrink and drinkSounds or eatSounds
		itemTable.functions = itemTable.functions or {}
		itemTable.functions.Consume = CreateConsumeFunction(data.isDrink)
	end
end
