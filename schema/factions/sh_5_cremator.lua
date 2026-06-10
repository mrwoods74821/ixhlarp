FACTION.name = "Cremator"
FACTION.description = "A Combine synth — a bioengineered construct built for sanitation. Tall, aproned, and wielding a mounted immolator for the discreet disposal of remains."
FACTION.color = Color(127, 0, 0, 255)
FACTION.isDefault = false
FACTION.icon = "icons/npc_icon_combineclaw.png"
FACTION.models = {
	"models/wn7new/combine_cremator/cremator.mdl"
}

function FACTION:OnCharacterCreated(client, character)
end

FACTION_CREMATOR = FACTION.index
