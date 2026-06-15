FACTION.name = "Vortigaunt"
FACTION.description = "A sentient xenotheric species from the borderworld. Gifted with the ability to channel Vortessence and bound by a collective kinship."
FACTION.color = Color(191, 255, 127, 255)
FACTION.isDefault = true
FACTION.icon = "icons/npc_icon_vortigaunt.png"

FACTION.models = {
	"models/c8reforged/aliens/vortigaunt.mdl"
}

function FACTION:OnCharacterCreated(client, character)
end

if (SERVER) then
	function FACTION:OnSpawn(client)
		local character = client:GetCharacter()
		if (character and ix.slots and ix.slots.EquipVortigauntSlaveGear) then
			ix.slots.EquipVortigauntSlaveGear(character)
		end
	end

	function FACTION:OnTransferred(character)
		if (ix.slots and ix.slots.EquipVortigauntSlaveGear) then
			ix.slots.EquipVortigauntSlaveGear(character)
		end
	end
end

FACTION_VORTIGAUNT = FACTION.index
