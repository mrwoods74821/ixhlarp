FACTION.name = "Civil Protection"
FACTION.description = "The Combine's human law-enforcement arm. Volunteers conscripted to police the citizenry in exchange for privileges and rations."
FACTION.color = Color(127, 159, 255, 255)
FACTION.isDefault = false
FACTION.icon = "icons/npc_icon_civilprotection.png"
FACTION.models = {
	"models/synapse/combine/civil_protection.mdl"
}

function FACTION:OnCharacterCreated(client, character)
end

if (SERVER) then
	function FACTION:OnSpawn(client)
		local character = client:GetCharacter()
		if (character and ix.slots and ix.slots.EquipCPClothing) then
			ix.slots.EquipCPClothing(character)
		end
	end

	function FACTION:OnTransferred(character)
		if (ix.slots and ix.slots.EquipCPClothing) then
			ix.slots.EquipCPClothing(character)
		end
	end
end

FACTION_CPF = FACTION.index

FACTION.ranks = {
	{"00", "00", "A freshly conscripted unit. Standard patrol and enforcement duties."},
	{"25", "25", "A proven unit cleared for routine policing and checkpoints."},
	{"50", "50", "A senior unit entrusted with lead patrols and escalated response."},
	{"RL",  "RL", "Rank Leader. Commands a squad and directs lower-ranking units."},
}