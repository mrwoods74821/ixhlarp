FACTION.name = "Civil Protection"
FACTION.description = "The Combine's human law-enforcement arm. Volunteers conscripted to police the citizenry in exchange for privileges and rations."
FACTION.color = Color(127, 159, 255, 255)
FACTION.isDefault = false
FACTION.models = {
	"models/synapse/combine/civil_protection.mdl"
}

function FACTION:OnCharacterCreated(client, character)
end

FACTION_CPF = FACTION.index
