-- Network strings
util.AddNetworkString("ixLuggageUpdate")
util.AddNetworkString("ixButtonGesture")

-- Cremator big-hit flinch: a single hit above the threshold freezes the player
-- and plays flinch01. These constants are server-only (the flinch hook is here).
local CREMATOR_FLINCH_SEQ = "flinch01"
local CREMATOR_FLINCH_FREEZE_TIME = 4
local CREMATOR_FLINCH_DAMAGE_THRESHOLD = 25

-- Grunt flinch: large hits play a random flinch sequence and freeze for 1 second.
local GRUNT_FLINCH_SEQUENCES = {"new_flinch_01", "new_flinch_02"}
local GRUNT_FLINCH_FREEZE_TIME = 1
local GRUNT_FLINCH_DAMAGE_THRESHOLD = 25

-- Grunt death: play a death animation before creating the ragdoll.
local GRUNT_DEATH_SEQUENCES = {}
for i = 1, 12 do
	GRUNT_DEATH_SEQUENCES[#GRUNT_DEATH_SEQUENCES + 1] = "new_death_" .. string.format("%02d", i)
end

-- Play pickup animation when taking any item (citizens and CPF only)
hook.Add("PlayerInteractItem", "ixPickupAnimation", function(client, action, item)
	if (action != "take") then return end

	local character = client:GetCharacter()
	if (!character) then return end

	local faction = character:GetFaction()
	if (faction != FACTION_CITIZEN and faction != FACTION_CPF) then return end

	client:ForceSequence("pickup", nil, nil, true)
end)

-- Play door opening animation for citizens
function PLUGIN:PlayerUseDoor(client, door)
	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_CITIZEN) then return end

	if (client:KeyDown(IN_SPEED)) then return end

	client:LeaveSequence()
	client:ForceSequence("open_door_away", nil, 1, false)
	client:SetPlaybackRate(1.3)
end

-- Play button press gesture when interacting with map buttons
function PLUGIN:PlayerUse(client, entity)
	if (!IsValid(entity)) then return end
	if (entity:IsDoor()) then return end

	local class = entity:GetClass()
	if (!class:find("button")) then return end

	local character = client:GetCharacter()
	if (!character) then return end

	local faction = character:GetFaction()
	if (faction != FACTION_CITIZEN and faction != FACTION_CPF) then return end

	local seqName = (faction == FACTION_CPF) and "buttonfront" or "gesturebutton"

	if (client:GetNetVar("forcedSequence")) then
		timer.Remove("ixSeq" .. client:EntIndex())
		client:LeaveSequence()
	end

	client:SetMoveType(MOVETYPE_NONE)
	timer.Create("ixBtnFreeze" .. client:EntIndex(), 1, 1, function()
		if (IsValid(client)) then
			client:SetMoveType(MOVETYPE_WALK)
		end
	end)

	-- Network gesture to all clients
	net.Start("ixButtonGesture")
		net.WriteEntity(client)
		net.WriteString(seqName)
	net.Broadcast()
end

-- Notify clients immediately when a player takes or drops luggage
hook.Add("PlayerInteractItem", "ixLuggageSync", function(client, action, item)
	if (item.uniqueID == "luggage") then
		if (action == "take") then
			net.Start("ixLuggageUpdate")
				net.WriteEntity(client)
				net.WriteBool(true)
			net.Broadcast()
		elseif (action == "drop") then
			net.Start("ixLuggageUpdate")
				net.WriteEntity(client)
				net.WriteBool(false)
			net.Broadcast()
		end
	end
end)

-- Cremator: taking a single hit of more than CREMATOR_FLINCH_DAMAGE_THRESHOLD
-- freezes the player for CREMATOR_FLINCH_FREEZE_TIME seconds and plays the
-- flinch01 sequence. ForceSequence handles the freeze (MOVETYPE_NONE), the
-- networked sequence playback, and the auto-release after the duration — so the
-- timer is implicit and the player keeps control once it elapses.
hook.Add("EntityTakeDamage", "ixCrematorFlinch", function(client, dmgInfo)
	if (!IsValid(client) or !client:IsPlayer()) then return end

	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_CREMATOR) then return end

	if (dmgInfo:GetDamage() <= CREMATOR_FLINCH_DAMAGE_THRESHOLD) then return end

	-- LeaveSequence first so a prior one-shot (if any) cleans up before we re-freeze.
	client:LeaveSequence()
	client:ForceSequence(CREMATOR_FLINCH_SEQ, nil, CREMATOR_FLINCH_FREEZE_TIME, false)
end)

-- Grunt: taking a single hit above the threshold freezes the player for 1 second
-- and plays a randomly chosen flinch sequence.
hook.Add("EntityTakeDamage", "ixGruntFlinch", function(client, dmgInfo)
	if (!IsValid(client) or !client:IsPlayer()) then return end

	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_IRT) then return end

	if (dmgInfo:GetDamage() <= GRUNT_FLINCH_DAMAGE_THRESHOLD) then return end

	client:LeaveSequence()
	local seq = GRUNT_FLINCH_SEQUENCES[math.random(1, #GRUNT_FLINCH_SEQUENCES)]
	client:ForceSequence(seq, nil, GRUNT_FLINCH_FREEZE_TIME, false)
end)

-- Track IRT players currently in a death animation so the ragdoll is delayed.
local gruntDeathAnims = {}

-- Suppress the automatic ragdoll for IRT players; it will be created after
-- the death animation finishes.
hook.Add("ShouldSpawnClientRagdoll", "ixGruntDeathAnim", function(client)
	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_IRT) then return end

	return false
end)

-- Play a random death sequence instead of immediately ragdolling.
hook.Add("DoPlayerDeath", "ixGruntDeathAnim", function(client, attacker, dmgInfo)
	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_IRT) then return end

	local seqName = GRUNT_DEATH_SEQUENCES[math.random(1, #GRUNT_DEATH_SEQUENCES)]
	local seq = client:LookupSequence(seqName)
	local duration = client:SequenceDuration(seq)

	if (duration <= 0) then duration = 2 end

	gruntDeathAnims[client] = true
	client:SetNetVar("gruntDeathAnim", true)
	client:ForceSequence(seqName, nil, duration, false)

	timer.Simple(duration, function()
		gruntDeathAnims[client] = nil

		if (!IsValid(client)) then return end

		client:SetNetVar("gruntDeathAnim")
		client:CreateRagdoll()
	end)
end)

-- Grunt grenade throw: plays the custom throw animation when an IRT player attacks
-- with a grenade holdtype weapon.
local GRUNT_GRENADE_THROW_SEQ = "com_grunt_grenade_throw_all"

hook.Add("StartCommand", "ixGruntGrenadeThrow", function(client, cmd)
	if (!client:Alive()) then return end

	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_IRT) then return end

	if (!cmd:KeyDown(IN_ATTACK)) then return end

	local weapon = client:GetActiveWeapon()
	if (!IsValid(weapon)) then return end

	local holdType = weapon.HoldType or weapon:GetHoldType()
	if (holdType != "grenade" and holdType != "slam") then return end

	if (client.ixGruntGrenadeCooldown and client.ixGruntGrenadeCooldown > CurTime()) then return end

	client:ForceSequence(GRUNT_GRENADE_THROW_SEQ, nil, nil, true)
	client.ixGruntGrenadeCooldown = CurTime() + 2
end)
