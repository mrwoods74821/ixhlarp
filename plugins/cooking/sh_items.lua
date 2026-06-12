local items = {
	["cooking_flour"] = {
		name = "Flour",
		description = "A bag of white flour, essential for baking and cooking.",
		model = "models/hls/hawke/bag_flour_1.mdl",
		category = "Ingredients"
	},
	["cooking_bone"] = {
		name = "Bone",
		description = "A sturdy bone, perfect for making broths and soups.",
		model = "models/mosi/fallout4/props/junk/components/bone.mdl",
		category = "Ingredients"
	},
	["cooking_yeast"] = {
		name = "Yeast",
		description = "A small jar of active yeast, used to leaven bread, pies, and rolls.",
		model = "models/mosi/fnv/props/food/yeast.mdl",
		category = "Ingredients"
	},
	["cooking_honey_mesquite"] = {
		name = "Honey Mesquite",
		description = "A sweet honey mesquite pod, perfect for sweet rolls and sweet pastries.",
		model = "models/mosi/fnv/props/food/crops/honeymesquite.mdl",
		category = "Ingredients"
	},
	["dough"] = {
		name = "Dough",
		description = "A ball of soft, uncooked bread dough. Ready to be shaped and baked.",
		model = "models/willardnetworks/food/dough.mdl",
		category = "Ingredients"
	},
	["headcrab_gland"] = {
		name = "Headcrab Gland",
		description = "A raw, rubbery gland extracted from a headcrab. Prized by some for its potent flavor and used in stews and soups.",
		model = "models/hlvr/food/headcrab_gland.mdl",
		category = "Ingredients"
	},
	["propane_tank"] = {
		name = "Propane Canister",
		description = "A small, pressurized canister of propane gas, used to fuel stoves.",
		model = "models/props_junk/propane_tank001a.mdl",
		category = "Utilities"
	},
	["firewood"] = {
		name = "Firewood",
		description = "A bundle of dry firewood, essential for lighting and maintaining campfires.",
		model = "models/props_wasteland/wood_splinter01a.mdl",
		category = "Utilities"
	},
	["matches"] = {
		name = "Box of Matches",
		description = "A small cardboard box filled with safety matches, perfect for starting fires.",
		model = "models/props_lab/box01a.mdl",
		category = "Utilities"
	}
}

for uniqueID, data in pairs(items) do
	local itemTable = ix.item.Register(uniqueID, nil, false, nil, true)
	if (itemTable) then
		itemTable.name = data.name
		itemTable.description = data.description
		itemTable.model = data.model
		itemTable.width = 1
		itemTable.height = 1
		itemTable.category = data.category
	end
end
