
Schema.name = "Half-Life Alyx Roleplay"
Schema.author = "dayflare"
Schema.description = "A schema based on Half-Life Alyx."

-- Include netstream
ix.util.Include("libs/thirdparty/sh_netstream2.lua")
ix.util.Include("sh_commands.lua")
ix.util.Include("sh_voices.lua")
ix.util.Include("cl_schema.lua")
ix.util.Include("sv_schema.lua")
ix.util.IncludeDir("hooks")
ix.util.IncludeDir("meta")

ix.currency.symbol = "$T"
ix.currency.singular = "token"
ix.currency.plural = "tokens"

local config = {
    color = Color(233, 184, 81),
    music = "ixhlarp/hla-menu.mp3",
    communityURL = "https://discord.gg/MmeKrMA3W3",
    font = "Arial",
    genericFont = "Arial",
    intro = true,
    areaTickTime = 0.5,
	allowVoice = true,
    thirdperson = true,
    vignette = true,
    allowBusiness = false,
    allowGlobalOOC = false,
    allowPersonalFootstepVolume = true,
    --chatColor = Color(173, 177, 225),
    --chatListenColor = Color(252, 255, 186),
    maxCharacters = 1,
	inventoryHeight = 4,
	inventoryWidth = 6,
    walkSpeed = 70,
    runSpeed = 200,
    staminaDrain = 1,
	punchStamina = 5,
    staminaCrouchRegeneration = 2.20,
    staminaRegeneration = 2.10,
    spawnTime = 5,
}

for k, v in pairs(config) do
    ix.config.SetDefault(k, v)
    ix.config.ForceSet(k, v)
end

ix.flag.Add("S", "Access to the spawn menu.")
ix.flag.Add("s", "Access to the context menu.")

ix.anim.SetModelClass("models/willardnetworks/citizens/male01.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male02.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male03.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male04.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male05.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male06.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male07.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male08.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male09.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/male10.mdl", "citizen_male")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_01.mdl", "citizen_female")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_02.mdl", "citizen_female")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_03.mdl", "citizen_female")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_04.mdl", "citizen_female")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_06.mdl", "citizen_female")
ix.anim.SetModelClass("models/willardnetworks/citizens/female_07.mdl", "citizen_female")
ix.anim.SetModelClass("models/synapse/vortigaunt.mdl", "vortigaunt")
ix.anim.SetModelClass("models/synapse/combine/civil_protection.mdl", "metrocop")
-- The Cremator's cremator anim class is registered from the animations plugin
-- (plugins/animations/sh_anims.lua), which defines the class table itself. It
-- can't live here: the schema loads before schema plugins, so ix.anim.cremator
-- doesn't exist yet and SetModelClass would error on the validity guard.
