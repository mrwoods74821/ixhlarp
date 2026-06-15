local PLUGIN = PLUGIN

PLUGIN.name = "Animations"
PLUGIN.description = "Custom player-model animation classes, faction idle overrides, and item interaction animations."
PLUGIN.author = "Dayflare"

ix.util.Include("sh_anims.lua")

-- ============================================================================
-- CONSTANTS
-- ============================================================================

local GRUNT_IDLE_SEQ = "idle_rifle"
local GRUNT_WALK_SEQ = "metrocop_walkeasy_all"
local GRUNT_SPRINT_SEQ = "sprint_alt_all"
local GRUNT_WALK_HURT_SEQ = "limp_all"
local GRUNT_SPRINT_HURT_SEQ = "stumble_n"

local GRUNT_HURT_HEALTH = 75
PLUGIN.GRUNT_HURT_HEALTH = GRUNT_HURT_HEALTH

local GRUNT_RAISE_SEQ = "idle_to_combat"
PLUGIN.GRUNT_RAISE_SEQ = GRUNT_RAISE_SEQ

local GRUNT_LOWER_SEQ = "combat_to_idle"
PLUGIN.GRUNT_LOWER_SEQ = GRUNT_LOWER_SEQ

local GRUNT_LOWER_PLAYBACK_RATE = 5
PLUGIN.GRUNT_LOWER_PLAYBACK_RATE = GRUNT_LOWER_PLAYBACK_RATE

local LADDER_CLIMB_SPEED = 48

local GRUNT_FIRE_GESTURE = "shoot_smg_gest"
PLUGIN.GRUNT_FIRE_GESTURE = GRUNT_FIRE_GESTURE

local CPF_IDLE_SEQUENCES = {
	melee = {"idle_01", "idle_02", "idle_03", "idle_04", "idle_06"},
	smg = {"idle_08_smg", "idle_09_smg_singlehand", "idle_10_smg_doublehand"},
	pistol = {"idle_13_pistol"},
	unarmed = {"idle_11_unarmed", "idle_12_unarmed"}
}

local VORTIGAUNT_IDLE_SEQUENCES = {
	unarmed = {"idle01", "idle_ready"}
}

local CPF_HOLDTYPE_CATEGORIES = {
	melee = {melee = true, melee2 = true, knife = true, slam = true},
	smg = {smg = true, ar2 = true, shotgun = true},
	pistol = {pistol = true}
}

local DOOR_OPEN_SEQ = "action_dooropen"
PLUGIN.DOOR_OPEN_SEQ = DOOR_OPEN_SEQ

local PICKUP_SEQ = "pickup"
PLUGIN.PICKUP_SEQ = PICKUP_SEQ

local GRUNT_FLINCH_SEQUENCES = {
	"new_flinch_01",
	"new_flinch_02"
}
PLUGIN.GRUNT_FLINCH_SEQUENCES = GRUNT_FLINCH_SEQUENCES

local GRUNT_DEATH_SEQUENCES = {}
for i = 1, 12 do
	GRUNT_DEATH_SEQUENCES[#GRUNT_DEATH_SEQUENCES + 1] = "new_death_" .. string.format("%02d", i)
end
PLUGIN.GRUNT_DEATH_SEQUENCES = GRUNT_DEATH_SEQUENCES

-- ============================================================================
-- DEBUGGING
-- ============================================================================

PLUGIN.DebugAnimations = false

local debugThrottle = {}

local function AnimDebug(client, msg)
	if (!PLUGIN.DebugAnimations) then return end

	local now = CurTime()
	local key = client:EntIndex()

	if ((debugThrottle[key] or 0) > now) then return end
	debugThrottle[key] = now + 0.33

	local realm = SERVER and "[SV]" or "[CL]"
	print(realm .. " Anim[" .. key .. "]: " .. msg)
end

local function SeqName(client, seqId)
	if (!seqId or seqId <= 0) then return "nil/invalid" end
	local name = client:GetSequenceName(seqId)
	if (!name or name == "") then return "#" .. seqId end
	return name .. "(#" .. seqId .. ")"
end

-- ============================================================================
-- HELPERS
-- ============================================================================

function PLUGIN:HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end

	local inventory = character:GetInventory()
	if (!inventory) then return false end

	return inventory:HasItem("luggage") != false
end

function PLUGIN:GetIdleCategory(client)
	local weapon = client:GetActiveWeapon()
	if (!IsValid(weapon)) then return "unarmed" end

	local class = weapon:GetClass()
	if (class == "ix_hands" or class == "none") then return "unarmed" end

	local holdType = weapon:GetHoldType()

	for category, holdTypes in pairs(CPF_HOLDTYPE_CATEGORIES) do
		if (holdTypes[holdType]) then
			return category
		end
	end

	return "unarmed"
end

-- Apply a faction's randomized idle for a standing player. `sequences` maps an
-- idle category to its candidate sequences; `stateKey` namespaces the per-player
-- state (chosen category/sequence/moving flag) so factions don't clobber each
-- other. Both client and server run this independently with the same inputs,
-- keeping CalcMainActivity in sync.
local function ApplyFactionIdle(client, act, character, sequences, stateKey)
	local moving = (act == ACT_MP_WALK or act == ACT_MP_RUN or act == ACT_MP_CROUCHWALK)

	if (moving) then
		client[stateKey .. "Moving"] = true
		return false
	end

	if (act != ACT_MP_STAND_IDLE or client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then
		return false
	end

	-- Don't override if a forced sequence (gesture, turn, door, etc.) is active
	if (client:GetNetVar("forcedSequence")) then
		return false
	end

	local category = PLUGIN:GetIdleCategory(client)

	if (!category or !sequences[category]) then
		return false
	end

	local candidates = sequences[category]

	if (client[stateKey .. "Category"] != category or
		client[stateKey .. "Moving"] != false or
		client[stateKey .. "Seq"] == nil) then
		client[stateKey .. "Category"] = category
		local count = (client[stateKey .. "RollCount"] or 0) + 1
		client[stateKey .. "RollCount"] = count
		client[stateKey .. "Seq"] = candidates[((client:EntIndex() + count) % #candidates) + 1]
	end

	client[stateKey .. "Moving"] = false
	local seqId = client:LookupSequence(client[stateKey .. "Seq"])
	if (!seqId or seqId <= 0) then
		return false
	end

	client.CalcSeqOverride = seqId
	AnimDebug(client, stateKey .. " act=" .. act .. " cat=" .. category .. " seq=" .. SeqName(client, seqId))

	return true
end

-- Apply Grunt idle/walk/run overrides. Raise/lower transitions are handled by
-- the server-side Think hook (which calls ForceSequence) so we never call
-- server-only functions from TranslateActivity. If a forced sequence is active
-- (transition, door, button, etc.) CalcMainActivity handles it first, so we
-- just return early to avoid conflicting overrides.
local function ApplyGruntAnim(client, act)
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then
		return false
	end

	-- Let CalcMainActivity handle forced sequences (transitions, flinch, death, etc.)
	if (client:GetNetVar("forcedSequence")) then
		return false
	end

	local hurt = (client:Health() <= GRUNT_HURT_HEALTH)

	if (act == ACT_MP_STAND_IDLE or act == ACT_MP_CROUCH_IDLE) then
		local seqId = client:LookupSequence(GRUNT_IDLE_SEQ)
		if (seqId and seqId > 0) then
			client.CalcSeqOverride = seqId
			AnimDebug(client, "GruntIdle act=" .. act .. " seq=" .. SeqName(client, seqId))
			return true
		end
	end

	if (act == ACT_MP_WALK or act == ACT_MP_CROUCHWALK) then
		local seq = hurt and GRUNT_WALK_HURT_SEQ or GRUNT_WALK_SEQ
		local seqId = client:LookupSequence(seq)
		if (seqId and seqId > 0) then
			client.CalcSeqOverride = seqId
			AnimDebug(client, "GruntWalk act=" .. act .. " seq=" .. SeqName(client, seqId))
			return true
		end
	end

	if (act == ACT_MP_RUN) then
		local seq = hurt and GRUNT_SPRINT_HURT_SEQ or GRUNT_SPRINT_SEQ
		local seqId = client:LookupSequence(seq)
		if (seqId and seqId > 0) then
			client.CalcSeqOverride = seqId
			AnimDebug(client, "GruntRun act=" .. act .. " seq=" .. SeqName(client, seqId))
			return true
		end
	end

	return false
end

-- ============================================================================
-- LADDER CLIMB SPEED (SHARED)
-- ============================================================================

-- Source's ladder movement ignores SetMaxClientSpeed/SetMaxSpeed (these only
-- affect ground movement, not the ladder code path). We store the pre-move
-- origin in SetupMove and retroactively clamp the position delta in FinishMove.
function PLUGIN:SetupMove(client, mv)
	if (client:GetMoveType() == MOVETYPE_LADDER) then
		client.ixLadderOrigin = mv:GetOrigin()
	else
		client.ixLadderOrigin = nil
	end
end

function PLUGIN:FinishMove(client, mv)
	if (client:GetMoveType() != MOVETYPE_LADDER or !client.ixLadderOrigin) then
		return
	end

	local startPos = client.ixLadderOrigin
	local endPos = mv:GetOrigin()
	local delta = endPos - startPos
	local dist = delta:Length()
	local maxDist = LADDER_CLIMB_SPEED * engine.TickInterval()

	if (dist > maxDist and dist > 0) then
		mv:SetOrigin(startPos + delta * (maxDist / dist))

		local vel = mv:GetVelocity()
		local velSpeed = vel:Length()

		if (velSpeed > LADDER_CLIMB_SPEED) then
			mv:SetVelocity(vel * (LADDER_CLIMB_SPEED / velSpeed))
		end
	end
end

-- ============================================================================
-- TRANSLATE ACTIVITY (SHARED)
-- ============================================================================

function PLUGIN:TranslateActivity(client, act)
	local character = client:GetCharacter()
	if (!character) then
		AnimDebug(client, "NoCharacter act=" .. act)
		return
	end

	-- Item animation override (sponge sequences for medical/consumable items)
	local animEnd = client:GetNW2Float("itemAnimEnd", 0)
	if (animEnd > CurTime() and !client:InVehicle() and client:GetMoveType() != MOVETYPE_NOCLIP and !client:GetNetVar("forcedSequence")) then
		local isCrouching = client:Crouching()
		local vel2d = client:GetVelocity():Length2D()
		local seqName

		if (isCrouching) then
			if (act == ACT_MP_CROUCHWALK or vel2d > 10) then
				seqName = "crouch_walk_sponge"
			else
				seqName = "crouchidlehide_sponge"
			end
		elseif (act == ACT_MP_RUN or vel2d > 250) then
			seqName = "run_all_sponge"
		elseif (act == ACT_MP_WALK or vel2d > 10) then
			seqName = "walk_all_sponge"
		else
			seqName = "idle_all_sponge"
		end

		local seqId = client:LookupSequence(seqName)
		if (seqId and seqId > 0) then
			client.CalcSeqOverride = seqId
			AnimDebug(client, "ItemAnim act=" .. act .. " seq=" .. SeqName(client, seqId))
			return act
		end
	end

	local faction = character:GetFaction()

	-- Return a non-nil value whenever we set CalcSeqOverride so Helix's
	-- GM:TranslateActivity does not run afterwards and overwrite our choice.
	if (faction == FACTION_IRT) then
		if (ApplyGruntAnim(client, act)) then
			return act
		end
	elseif (faction == FACTION_CPF) then
		if (ApplyFactionIdle(client, act, character, CPF_IDLE_SEQUENCES, "ixCPFIdle")) then
			return act
		end
	elseif (faction == FACTION_VORTIGAUNT) then
		if (ApplyFactionIdle(client, act, character, VORTIGAUNT_IDLE_SEQUENCES, "ixVortIdle")) then
			return act
		end
	end

	AnimDebug(client, "NoOverride act=" .. act .. " faction=" .. faction)
end

-- ============================================================================
-- DO ANIMATION EVENT (suppress default grunt attack gesture)
-- ============================================================================

function PLUGIN:DoAnimationEvent(client, event, data)
	if (event == PLAYERANIMEVENT_ATTACK_PRIMARY) then
		if (client.ixAnimModelClass == "grunt") then
			local weapon = client:GetActiveWeapon()
			if (IsValid(weapon)) then
				local holdType = weapon.HoldType or weapon:GetHoldType()
				if (holdType == "smg" or holdType == "ar2") then
					-- Suppress the default gesture so our custom one (in cl_plugin.lua Think) takes over
					return ACT_VM_PRIMARYATTACK
				end
			end
		end
	end
end

-- ============================================================================
-- REALM INCLUDES
-- ============================================================================

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
