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

FACTION_VORTIGAUNT = FACTION.index
