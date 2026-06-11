FACTION.name = "Citizen"
FACTION.description = "A human resident of a Combine-controlled city. Rationed, surveilled, and relocated at the will of the Combine."
FACTION.color = Color(150, 125, 100, 255)
FACTION.isDefault = true
FACTION.icon = "icons/npc_icon_citizen.png"

FACTION.models = {
	"models/resonance/citizens/male01.mdl",
	"models/resonance/citizens/male02.mdl",
	"models/resonance/citizens/male03.mdl",
	"models/resonance/citizens/male04.mdl",
	"models/resonance/citizens/male05.mdl",
	"models/resonance/citizens/male06.mdl",
	"models/resonance/citizens/male07.mdl",
	"models/resonance/citizens/male08.mdl",
	"models/resonance/citizens/male09.mdl",
	"models/resonance/citizens/male10.mdl",
	"models/resonance/citizens/female_01.mdl",
	"models/resonance/citizens/female_02.mdl",
	"models/resonance/citizens/female_03.mdl",
	"models/resonance/citizens/female_04.mdl",
	"models/resonance/citizens/female_06.mdl",
	"models/resonance/citizens/female_07.mdl"
}

function FACTION:OnCharacterCreated(client, character)
	local inventory = character:GetInventory()

	if (inventory) then
		inventory:Add("luggage", 1)
		inventory:Add("relocation_coupon", 1)
	end
end

FACTION_CITIZEN = FACTION.index
