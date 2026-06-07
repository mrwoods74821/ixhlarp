-- Custom player-model animation classes for models that aren't covered by the
-- Helix stock set (citizen_male/female, metrocop, overwatch, vortigaunt, player,
-- zombie, fastZombie). Each class is a nested table:
--   ix.anim.<class>[<holdType>][<ACT_MP_*>] = {lowered, raised}
-- where an entry is either an ACT_* integer (returned from TranslateActivity) or
-- a string sequence name (resolved via client:LookupSequence into CalcSeqOverride).
-- See helix/gamemode/core/libs/sh_anims.lua and hooks/sh_hooks.lua for the engine.

-- Cremator: a Combine synth. The mounted immolator is treated as a single stance
-- regardless of hold type, so every weapon category resolves to the same set.
-- The idle/walk/run entries below are picked up by TranslateActivity, but the
-- actual idle (firebreathing1/firebreathing2/idle01), the hurt walk, and the big-
-- hit flinch are layered on top in sh_plugin.lua (TranslateActivity) so they can
-- be randomized and react to health/damage rather than being static.
ix.anim.cremator = {
	normal = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	pistol = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	smg = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	shotgun = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	grenade = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	melee = {
		[ACT_MP_STAND_IDLE] = {"idle01", "idle01"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"walk", "walk"},
		[ACT_MP_CROUCHWALK] = {"walk", "walk"},
		[ACT_MP_RUN] = {"walk", "walk"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	glide = ACT_GLIDE
}

-- Register the schema's Cremator model against the class defined above. Done here
-- (not in sh_schema.lua) because schema plugins load AFTER the schema, so the
-- class table must already exist when SetModelClass runs its validity check.
-- SetModelClass lowercases the model and GetModelClass re-reads it on every
-- PlayerModelChanged, so registering late is safe.
ix.anim.SetModelClass("models/wn7new/combine_cremator/cremator.mdl", "cremator")

-- Combine Grunt: transhuman infantry. Entirely custom sequences — the idle/walk/sprint
-- overrides below are layered on in sh_plugin.lua (TranslateActivity) so they can react
-- to health state. The table here exists so SetModelClass can register the model and
-- ix.anim recognises the class, but every stance resolves to the same set since the
-- grunt always holds a rifle.
ix.anim.grunt = {
	normal = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	pistol = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	smg = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	shotgun = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	grenade = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	melee = {
		[ACT_MP_STAND_IDLE] = {"idle_rifle", "idle_rifle"},
		[ACT_MP_CROUCH_IDLE] = {ACT_CROUCHIDLE, ACT_CROUCHIDLE},
		[ACT_MP_WALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_CROUCHWALK] = {"metrocop_walkeasy_all", "metrocop_walkeasy_all"},
		[ACT_MP_RUN] = {"sprint_alt_all", "sprint_alt_all"},
		[ACT_LAND] = {ACT_RESET, ACT_RESET}
	},
	glide = ACT_GLIDE
}

ix.anim.SetModelClass("models/characters/combine/combine_grunt.mdl", "grunt")
