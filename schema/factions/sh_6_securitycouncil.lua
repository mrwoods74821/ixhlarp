FACTION.name = "Security Council"
FACTION.description = "The human public face of the Combine — appointed representatives and administrators who liaise between the occupier and the occupied. Privileged, polished, and answerable only to the Benefactors."
FACTION.color = Color(180, 90, 200, 255)
FACTION.isDefault = false
FACTION.icon = "icons/faction_combinecity.png"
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
end

FACTION_SECURITYCOUNCIL = FACTION.index
