local PLUGIN = PLUGIN

PLUGIN.name = "Luggage"
PLUGIN.description = "Luggage animation overrides and prop attachment for citizen faction."
PLUGIN.author = "Dayflare"

-- ============================================================================
-- CONSTANTS
-- ============================================================================

local LUGGAGE_IDLE_SEQ = "d1_t01_luggage_idle"
local LUGGAGE_WALK_SEQ = "luggage_walk_all"

local LUGGAGE_ANIM_TABLE = {
	[ACT_MP_STAND_IDLE] = {LUGGAGE_IDLE_SEQ, LUGGAGE_IDLE_SEQ},
	[ACT_MP_CROUCH_IDLE] = {ACT_COVER_LOW, ACT_COVER_LOW},
	[ACT_MP_WALK] = {LUGGAGE_WALK_SEQ, LUGGAGE_WALK_SEQ},
	[ACT_MP_CROUCHWALK] = {ACT_WALK_CROUCH, ACT_WALK_CROUCH},
	[ACT_MP_RUN] = {LUGGAGE_WALK_SEQ, LUGGAGE_WALK_SEQ},
	[ACT_LAND] = {ACT_RESET, ACT_RESET}
}

-- ============================================================================
-- HELPERS
-- ============================================================================

local function HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end

	local inventory = character:GetInventory()
	if (!inventory) then return false end

	return inventory:HasItem("luggage") != false
end

-- ============================================================================
-- TRANSLATE ACTIVITY (SHARED)
-- ============================================================================

function PLUGIN:TranslateActivity(client, act)
	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_CITIZEN) then return end
	if (!HasLuggage(client)) then return end
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local modelClass = client.ixAnimModelClass or "player"
	if (modelClass != "citizen_male" and modelClass != "citizen_female") then return end

	if (client:LookupSequence(LUGGAGE_IDLE_SEQ) >= 0 and client:LookupSequence(LUGGAGE_WALK_SEQ) >= 0) then
		client.ixAnimTable = LUGGAGE_ANIM_TABLE

		if (act == ACT_MP_RUN) then
			client.ixLuggageRunning = true
		end
	end
end

-- ============================================================================
-- UPDATE ANIMATION
-- ============================================================================

function PLUGIN:UpdateAnimation(client, velocity, maxseqgroundspeed)
	if (!HasLuggage(client)) then return end
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local modelClass = client.ixAnimModelClass or "player"
	if (modelClass != "citizen_male" and modelClass != "citizen_female") then return end

	if (!client.ixLuggageRunning) then return end
	client.ixLuggageRunning = nil

	local walkSpeed = client:GetWalkSpeed()
	local runSpeed = client:GetRunSpeed()

	if (walkSpeed > 0 and runSpeed > walkSpeed) then
		client:SetPlaybackRate(runSpeed / walkSpeed)
	end
end

-- ============================================================================
-- REALM INCLUDES
-- ============================================================================

ix.util.Include("cl_plugin.lua")
