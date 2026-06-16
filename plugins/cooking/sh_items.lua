local items = {
	["cooking_flour"] = {
		name = "Flour",
		description = "A bag of white flour, essential for baking and cooking.",
		model = "models/hls/hawke/bag_flour_1.mdl",
		category = "Resources",
		weight = 0.6
	},
	["cooking_bone"] = {
		name = "Bone",
		description = "A sturdy bone, perfect for making broths and soups.",
		model = "models/mosi/fallout4/props/junk/components/bone.mdl",
		category = "Resources",
		weight = 0.3
	},
	["cooking_yeast"] = {
		name = "Yeast",
		description = "A small jar of active yeast, used to leaven bread, pies, and rolls.",
		model = "models/mosi/fnv/props/food/yeast.mdl",
		category = "Resources",
		weight = 0.2
	},
	["cooking_honey_mesquite"] = {
		name = "Honey Mesquite",
		description = "A sweet honey mesquite pod, perfect for sweet rolls and sweet pastries.",
		model = "models/mosi/fnv/props/food/crops/honeymesquite.mdl",
		category = "Resources",
		weight = 0.2
	},
	["dough"] = {
		name = "Dough",
		description = "A ball of soft, uncooked bread dough. Ready to be shaped and baked.",
		model = "models/willardnetworks/food/dough.mdl",
		category = "Resources",
		weight = 0.5
	},
	["headcrab_gland"] = {
		name = "Headcrab Gland",
		description = "A raw, rubbery gland extracted from a headcrab. Prized by some for its potent flavor and used in stews and soups.",
		model = "models/hlvr/food/headcrab_gland.mdl",
		category = "Food",
		weight = 0.3
	}
}

for uniqueID, data in pairs(items) do
	local itemTable = ix.item.Register(uniqueID, "base_resources", false, nil, true)
	if (itemTable) then
		itemTable.name = data.name
		itemTable.description = data.description
		itemTable.model = data.model
		itemTable.width = 1
		itemTable.height = 1
		itemTable.weight = data.weight
		itemTable.category = data.category
	end
end
