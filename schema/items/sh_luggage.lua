ITEM.name = "Luggage"
ITEM.description = "A worn passenger suitcase."
ITEM.model = Model("models/props_c17/SuitCase_Passenger_Physics.mdl")
ITEM.category = "Storage"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 2.0

if (SERVER) then
	ITEM.hooks["drop"] = function(item, data)
		local client = item.player

		client:ForceSequence("d1_t01_luggage_drop", function()
			if (!IsValid(client)) then return end

			item:Transfer(nil, nil, nil, client)
			client:EmitSound("npc/zombie/foot_slide" .. math.random(1, 3) .. ".wav", 75, math.random(90, 120), 1)
		end, nil, true)

		return false
	end
end
