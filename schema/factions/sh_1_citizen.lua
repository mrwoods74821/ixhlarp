FACTION.name = "Citizen"
FACTION.description = "A human resident of a Combine-controlled city. Rationed, surveilled, and relocated at the will of the Combine."
FACTION.color = Color(150, 125, 100, 255)
FACTION.isDefault = true
FACTION.icon = "icons/npc_icon_citizen.png"

FACTION.models = {
	"models/willardnetworks/citizens/male01.mdl",
	"models/willardnetworks/citizens/male02.mdl",
	"models/willardnetworks/citizens/male03.mdl",
	"models/willardnetworks/citizens/male04.mdl",
	"models/willardnetworks/citizens/male05.mdl",
	"models/willardnetworks/citizens/male06.mdl",
	"models/willardnetworks/citizens/male07.mdl",
	"models/willardnetworks/citizens/male08.mdl",
	"models/willardnetworks/citizens/male09.mdl",
	"models/willardnetworks/citizens/male10.mdl",
	"models/willardnetworks/citizens/female_01.mdl",
	"models/willardnetworks/citizens/female_02.mdl",
	"models/willardnetworks/citizens/female_03.mdl",
	"models/willardnetworks/citizens/female_04.mdl",
	"models/willardnetworks/citizens/female_06.mdl",
	"models/willardnetworks/citizens/female_07.mdl",
}

function FACTION:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	if (inventory) then
		inventory:Add("luggage", 1)
		inventory:Add("relocation_coupon", 1)
	end
end

FACTION_CITIZEN = FACTION.index
