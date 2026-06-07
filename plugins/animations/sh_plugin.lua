PLUGIN.name = "Animations"
PLUGIN.description = "Luggage attachment system, luggage animation overrides, custom player-model animation classes, and item pickup animations."
PLUGIN.author = "Dayflare"

-- Custom player-model animation classes (ix.anim.cremator, ...). sh_anims.lua
-- also registers the Cremator model against its class, since the schema loads
-- before this plugin and can't reference the class itself. Load this first so
-- the Cremator idle/walk/flinch overrides below can rely on the class existing.
ix.util.Include("sh_anims.lua")

-- Luggage animation sequences
local LUGGAGE_IDLE_SEQ = "d1_t01_luggage_idle"
local LUGGAGE_WALK_SEQ = "luggage_walk_all"

-- Grunt animation sequences. Walk and sprint swap to hurt variants at low health.
local GRUNT_IDLE_SEQ = "idle_rifle"
local GRUNT_WALK_SEQ = "metrocop_walkeasy_all"
local GRUNT_SPRINT_SEQ = "sprint_alt_all"
local GRUNT_WALK_HURT_SEQ = "limp_all"
local GRUNT_SPRINT_HURT_SEQ = "stumble_n"

local GRUNT_HURT_HEALTH = 75

local GRUNT_RAISE_SEQ = "idle_to_combat"
local GRUNT_LOWER_SEQ = "combat_to_idle"
local GRUNT_LOWER_PLAYBACK_RATE = 5

local GRUNT_FIRE_GESTURE = "shoot_smg_gest"

-- Cremator idle sequences, randomized on each settle into a stand idle.
local CREMATOR_IDLE_SEQUENCES = {
	"firebreathing1", "firebreathing2", "idle01"
}

-- Cremator walk sequences. Swapped to the hurt variant while health is low.
local CREMATOR_WALK_SEQ = "walk"
local CREMATOR_WALK_HURT_SEQ = "walk_hurt"

-- Health at or below which the hurt walk plays instead of the normal walk.
local CREMATOR_HURT_HEALTH = 75

-- CPF idle sequences, grouped by weapon category. One entry is chosen at random
-- each time a CPF settles into a stand idle (or switches weapons) and held while
-- they remain still — so the idle doesn't flicker every frame.
local CPF_IDLE_SEQUENCES = {
	melee = {"idle_01", "idle_02", "idle_03", "idle_04", "idle_06"},
	smg = {"idle_08_smg", "idle_09_smg_singlehand", "idle_10_smg_doublehand"},
	pistol = {"idle_13_pistol"},
	unarmed = {"idle_11_unarmed", "idle_12_unarmed"}
}

-- Vortigaunt unarmed idle sequences, randomized on each settle into a stand idle.
local VORT_IDLE_SEQUENCES = {
	unarmed = {"idle01", "idle_ready"}
}

-- Weapon hold types that count as each CPF idle category.
local CPF_HOLDTYPE_CATEGORIES = {
	melee = {melee = true, melee2 = true, knife = true, slam = true},
	smg = {smg = true, ar2 = true, shotgun = true},
	pistol = {pistol = true}
}

-- Resolve a player's idle category from their active weapon.
-- ix_hands (or no weapon at all) is treated as unarmed. Returns nil for weapons
-- with an unmapped hold type so the caller can fall back to the default idle.
local function GetIdleCategory(client)
	local weapon = client:GetActiveWeapon()

	if (!IsValid(weapon)) then
		return "unarmed"
	end

	local class = weapon:GetClass()

	if (class == "ix_hands" or class == "none") then
		return "unarmed"
	end

	local holdType = weapon:GetHoldType()

	for category, holdTypes in pairs(CPF_HOLDTYPE_CATEGORIES) do
		if (holdTypes[holdType]) then
			return category
		end
	end

	return nil
end

-- Helper to check if a player has luggage in their inventory
local function HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end
	local inventory = character:GetInventory()
	if (!inventory) then return false end
	return inventory:HasItem("luggage") != false
end

-- Apply a faction's randomized idle for a standing player. `table` maps an idle
-- category to its candidate sequences; `stateKey` namespaces the per-player state
-- (chosen category/sequence/moving flag) so factions don't clobber each other.
-- Returns true when an idle sequence was applied.
local function ApplyFactionIdle(client, act, character, sequences, stateKey)
	local moving = (act == ACT_MP_WALK or act == ACT_MP_RUN or act == ACT_MP_CROUCHWALK)

	-- Mark the player as moving so the idle re-rolls on the next stop.
	if (moving) then
		client[stateKey .. "Moving"] = true
		return false
	end

	if (act != ACT_MP_STAND_IDLE or client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then
		return false
	end

	local category = GetIdleCategory(client)

	if (!category or !sequences[category]) then
		return false
	end

	local candidates = sequences[category]

	-- Re-roll the idle only when the player settles into a stop, switches weapon
	-- category, or first spawns — then hold it while they stand still.
	if (client[stateKey .. "Category"] != category or
		client[stateKey .. "Moving"] != false or
		client[stateKey .. "Seq"] == nil) then
		client[stateKey .. "Category"] = category
		client[stateKey .. "Seq"] = candidates[math.random(1, #candidates)]
	end

	client[stateKey .. "Moving"] = false
	client.CalcSeqOverride = client:LookupSequence(client[stateKey .. "Seq"])

	return true
end

-- Apply the Cremator's randomized idle and health-reactive walk. Unlike the CPF/
-- Vort helper above, the Cremator's idle is a flat list (no weapon categories),
-- so it gets its own routine. Returns true when an override was applied.
local function ApplyCrematorAnim(client, act)
	-- Randomized stand idle (firebreathing1/firebreathing2/idle01). Re-rolled on
	-- settle/first spawn and held while still, mirroring the CPF behaviour.
	local moving = (act == ACT_MP_WALK or act == ACT_MP_RUN or act == ACT_MP_CROUCHWALK)

	if (moving) then
		client.ixCrematorMoving = true
	elseif (act == ACT_MP_STAND_IDLE and !client:InVehicle() and client:GetMoveType() != MOVETYPE_NOCLIP) then
		if (client.ixCrematorMoving != false) then
			client.ixCrematorSeq = CREMATOR_IDLE_SEQUENCES[math.random(1, #CREMATOR_IDLE_SEQUENCES)]
		end

		client.ixCrematorMoving = false

		if (client.ixCrematorSeq) then
			client.CalcSeqOverride = client:LookupSequence(client.ixCrematorSeq)
			return true
		end
	end

	-- Walk/run: play the hurt walk while health is low, otherwise the normal walk.
	if (act == ACT_MP_WALK or act == ACT_MP_RUN or act == ACT_MP_CROUCHWALK) then
		local seq = (client:Health() <= CREMATOR_HURT_HEALTH) and CREMATOR_WALK_HURT_SEQ or CREMATOR_WALK_SEQ
		client.CalcSeqOverride = client:LookupSequence(seq)
		return true
	end

	return false
end

local function ApplyGruntAnim(client, act)
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then
		return false
	end

	local weapon = client:GetActiveWeapon()
	local holdType = IsValid(weapon) and (weapon.HoldType or weapon:GetHoldType()) or "normal"
	local hasGun = (holdType == "smg" or holdType == "ar2")

	if (hasGun) then
		local raised = client:IsWepRaised()
		local prevRaised = client.ixGruntWasRaised

		if (prevRaised == nil) then
			client.ixGruntWasRaised = raised
		elseif (prevRaised != raised) then
			client.ixGruntWasRaised = raised

			if (raised) then
				client:ForceSequence(GRUNT_RAISE_SEQ, function()
					if (IsValid(client)) then
						client.ixGruntTransitioning = nil
					end
				end, nil, true)
				client.ixGruntTransitioning = true
				return true
			else
				client:ForceSequence(GRUNT_LOWER_SEQ, function()
					if (IsValid(client)) then
						client.ixGruntTransitioning = nil
					end
				end, nil, true)
				client:SetPlaybackRate(GRUNT_LOWER_PLAYBACK_RATE)
				client.ixGruntTransitioning = true
				return true
			end
		end

		if (client.ixGruntTransitioning) then
			return true
		end
	end

	local hurt = (client:Health() <= GRUNT_HURT_HEALTH)

	if (act == ACT_MP_STAND_IDLE or act == ACT_MP_CROUCH_IDLE) then
		client.CalcSeqOverride = client:LookupSequence(GRUNT_IDLE_SEQ)
		return true
	end

	if (act == ACT_MP_WALK or act == ACT_MP_CROUCHWALK) then
		local seq = hurt and GRUNT_WALK_HURT_SEQ or GRUNT_WALK_SEQ
		client.CalcSeqOverride = client:LookupSequence(seq)
		return true
	end

	if (act == ACT_MP_RUN) then
		local seq = hurt and GRUNT_SPRINT_HURT_SEQ or GRUNT_SPRINT_SEQ
		client.CalcSeqOverride = client:LookupSequence(seq)
		return true
	end

	return false
end

-- Override animations when carrying luggage
function PLUGIN:TranslateActivity(client, act)
	local character = client:GetCharacter()

	if (character) then
		local faction = character:GetFaction()

		-- Cremator: randomized idle + health-reactive walk.
		if (faction == FACTION_CREMATOR) then
			if (ApplyCrematorAnim(client, act)) then
				return
			end
		-- Grunt: idle/walk/sprint with health-reactive hurt variants.
		elseif (faction == FACTION_IRT) then
			if (ApplyGruntAnim(client, act)) then
				return
			end
		-- CPF: randomized idle across weapon categories.
		elseif (faction == FACTION_CPF) then
			if (ApplyFactionIdle(client, act, character, CPF_IDLE_SEQUENCES, "ixCPFIdle")) then
				return
			end
		-- Vortigaunt: randomized unarmed idle.
		elseif (faction == FACTION_VORTIGAUNT) then
			if (ApplyFactionIdle(client, act, character, VORT_IDLE_SEQUENCES, "ixVortIdle")) then
				return
			end
		end
	end

	if (!HasLuggage(client)) then return end
	if (client:InVehicle()) then return end
	if (client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local modelClass = client.ixAnimModelClass or "player"

	-- Only apply to citizen-style models that have these sequences
	if (modelClass != "citizen_male" and modelClass != "citizen_female") then return end

	if (act == ACT_MP_STAND_IDLE) then
		client.CalcSeqOverride = client:LookupSequence(LUGGAGE_IDLE_SEQ)
	elseif (act == ACT_MP_WALK) then
		client.CalcSeqOverride = client:LookupSequence(LUGGAGE_WALK_SEQ)
	elseif (act == ACT_MP_RUN) then
		-- Use walk animation but speed it up via UpdateAnimation
		client.CalcSeqOverride = client:LookupSequence(LUGGAGE_WALK_SEQ)
		client.ixLuggageRunning = true
	end
end

-- Speed up the walk animation to match run speed when holding luggage
function PLUGIN:UpdateAnimation(client, moveData)
	if (!HasLuggage(client)) then return end
	if (!client.ixLuggageRunning) then return end

	client.ixLuggageRunning = nil

	local walkSpeed = client:GetWalkSpeed()
	local runSpeed = client:GetRunSpeed()

	if (walkSpeed > 0 and runSpeed > walkSpeed) then
		client:SetPlaybackRate(runSpeed / walkSpeed)
	end
end

-- Pull the server- and client-only code into the right realm. ix.util.Include
-- routes by the sh_/sv_/cl_ prefix automatically (and AddCSLuaFiles the client
-- file for us), so the realm guards in the original single file are no longer
-- needed inside the split files.
ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
