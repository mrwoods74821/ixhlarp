local PLUGIN = PLUGIN

-- ============================================================================
-- SERVER-SIDE ANIMATION STATE MANAGEMENT
-- ============================================================================

util.AddNetworkString("ixDoorGesture")
util.AddNetworkString("ixButtonGesture")

-- ============================================================================
-- CONSTANTS (server-only)
-- ============================================================================

local CREMATOR_FLINCH_SEQ = "flinch01"
local CREMATOR_FLINCH_FREEZE_TIME = 4
local CREMATOR_FLINCH_DAMAGE_THRESHOLD = 25

local GRUNT_FLINCH_FREEZE_TIME = 1
local GRUNT_FLINCH_DAMAGE_THRESHOLD = 25

local GRUNT_GRENADE_THROW_SEQ = "com_grunt_grenade_throw_all"

-- ============================================================================
-- THINK: GRUNT RAISE/LOWER
-- ============================================================================
-- Grunt weapon raise/lower transitions must use ForceSequence (a server-only
-- function), so they are detected and triggered here. Idle/walk/run animations
-- are computed locally in TranslateActivity on both client and server.
-- ============================================================================

function PLUGIN:PlayItemAnimation(client, item, duration, sound)
	if (!IsValid(client)) then return end
	
	-- Respect opt-out
	if (item.noHandAnimation) then return end
	
	local model = item.model or ""
	local isSWEP = item.class and item.class != "" and weapons.Get(item.class) != nil
	
	client:SetNW2Float("itemAnimEnd", CurTime() + (duration or 5))
	
	if (!isSWEP and model != "") then
		client:SetNW2String("itemAnimModel", model)
	else
		client:SetNW2String("itemAnimModel", "")
	end
	
	if (sound) then
		client:EmitSound(sound, 60, 100)
	end
end

-- ============================================================================
-- GENERIC ITEM USE ANIMATION
-- ============================================================================
-- Triggers the sponge animation + model-in-hand for ANY item that is used,
-- consumed, or equipped. Excludes take, drop, and unequip actions.
-- ============================================================================

hook.Add("PlayerInteractItem", "ixItemAnimation", function(client, action, item)
	if (!IsValid(client) or !item) then return end
	
	local lowerAction = string.lower(action)
	-- Skip pickup, drop, and unequip actions
	if (lowerAction == "take" or lowerAction == "drop" or lowerAction == "unequip") then
		return
	end
	
	-- For "equip" actions, skip only if the item has a SWEP class (SWEP Deploy will handle animation)
	if (lowerAction == "equip") then
		local isSWEP = item.class and item.class != "" and weapons.Get(item.class) != nil
		if (isSWEP) then return end
	end
	
	-- Don't animate for items that opt out
	if (item.noHandAnimation) then return end
	
	-- Don't animate for items that don't have a model
	if (!item.model or item.model == "") then return end
	
	local animPlugin = ix and ix.plugin and ix.plugin.Get and ix.plugin.Get("animations")
	if (animPlugin and animPlugin.PlayItemAnimation) then
		animPlugin:PlayItemAnimation(client, item, 5)
	end
end)

hook.Add("PlayerInteractItem", "ixDropAnimationStop", function(client, action, item)
	if (!IsValid(client) or !item) then return end

	local lowerAction = string.lower(action)
	if (lowerAction == "drop" or lowerAction == "unequip") then
		client:SetNW2Float("itemAnimEnd", 0)
		client:SetNW2String("itemAnimModel", "")
	end
end)

-- Play a drop gesture for resonance citizen models. Luggage is excluded because
-- it has its own dedicated drop sequence (sh_luggage.lua + PlayerSwitchWeapon).
-- ixDoorGesture is the plugin's generic gesture broadcaster (GESTURE_SLOT_CUSTOM).
hook.Add("PlayerInteractItem", "ixDropGesture", function(client, action, item)
	if (!IsValid(client) or !item) then return end

	if (string.lower(action) != "drop") then return end

	if (item.uniqueID == "luggage") then return end

	local modelClass = client.ixAnimModelClass or "player"
	if (modelClass != "citizen_male" and modelClass != "citizen_female") then return end

	net.Start("ixDoorGesture")
		net.WriteEntity(client)
		net.WriteString("g_drop_meleeweapon")
	net.Broadcast()
end)

-- ============================================================================
-- THINK: GRUNT RAISE/LOWER + ITEM ANIMATIONS
-- ============================================================================

function PLUGIN:Think()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end

		-- Item animation cleanup when expired
		local animEnd = client:GetNW2Float("itemAnimEnd", 0)
		if (animEnd > 0 and CurTime() >= animEnd) then
			client:SetNW2Float("itemAnimEnd", 0)
			client:SetNW2String("itemAnimModel", "")
		end

		local character = client:GetCharacter()
		if (!character) then continue end

		local faction = character:GetFaction()

		-- Grunt raise/lower transition detection (server-only)
		if (faction == FACTION_IRT) then
			local weapon = client:GetActiveWeapon()
			if (IsValid(weapon)) then
				local holdType = weapon.HoldType or weapon:GetHoldType()
				if (holdType == "smg" or holdType == "ar2") then
					local raised = client:IsWepRaised()
					local prev = client.ixLastGruntRaised

					if (prev != nil and prev != raised and !client:GetNetVar("forcedSequence")) then
						local seqName = raised and self.GRUNT_RAISE_SEQ or self.GRUNT_LOWER_SEQ
						local seqId = client:LookupSequence(seqName)
						local duration = (seqId and seqId > 0) and client:SequenceDuration(seqId) or 0.5

						if (duration > 0) then
							client:LeaveSequence()
							client:ForceSequence(seqName, function()
								if (IsValid(client)) then
									client:SetPlaybackRate(1)
								end
							end, duration, true)

							if (!raised) then
								client:SetPlaybackRate(self.GRUNT_LOWER_PLAYBACK_RATE)
							end
						end
					end

					client.ixLastGruntRaised = raised
				else
					client.ixLastGruntRaised = nil
				end
			else
				client.ixLastGruntRaised = nil
			end
		else
			client.ixLastGruntRaised = nil
		end
	end
end

-- ============================================================================
-- CHARACTER LOADED
-- ============================================================================

function PLUGIN:PlayerLoadedCharacter(client, character, lastCharacter)
	-- Only reset server-managed state; idle sequences are local per-player vars
	-- in TranslateActivity and self-correct on the next call.
	client:SetNetVar("gruntDeathAnim", nil)

	client.ixLastGruntRaised = nil
end

-- ============================================================================
-- PICKUP ANIMATION
-- ============================================================================

hook.Add("PlayerInteractItem", "ixPickupAnimation", function(client, action, item)
	if (action != "take") then return end

	local character = client:GetCharacter()
	if (!character) then return end

	local faction = character:GetFaction()
	if (faction != FACTION_CITIZEN and faction != FACTION_CPF) then return end

	client:LeaveSequence()
	client:ForceSequence(PLUGIN.PICKUP_SEQ, nil, 1, true)
end)

-- ============================================================================
-- DOOR OPEN GESTURE
-- ============================================================================
-- Plays action_dooropen as a gesture so the player can move freely.
-- ============================================================================

function PLUGIN:PlayerUseDoor(client, door)
	local character = client:GetCharacter()
	if (!character or character:GetFaction() != FACTION_CITIZEN) then return end
	if (client:KeyDown(IN_SPEED)) then return end

	local seqId = client:LookupSequence(self.DOOR_OPEN_SEQ)
	if (!seqId or seqId <= 0) then return end

	-- Broadcast gesture to all clients so movement is never blocked
	net.Start("ixDoorGesture")
		net.WriteEntity(client)
		net.WriteString(self.DOOR_OPEN_SEQ)
	net.Broadcast()
end

-- ============================================================================
-- BUTTON GESTURE
-- ============================================================================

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

	-- If moving, don't play the gesture
	if (client:GetVelocity():Length2D() > 10) then
		return
	end

	-- Broadcast gesture to all clients
	net.Start("ixButtonGesture")
		net.WriteEntity(client)
		net.WriteString(seqName)
	net.Broadcast()
end

-- ============================================================================
-- CREMATOR FLINCH
-- ============================================================================

hook.Add("EntityTakeDamage", "ixCrematorFlinch", function(client, dmgInfo)
	if (!IsValid(client) or !client:IsPlayer()) then return end
	if (!client:Alive()) then return end

	local character = client:GetCharacter()
	if (!character or character:GetClass() != CLASS_CREMATOR) then return end

	if (dmgInfo:GetDamage() <= CREMATOR_FLINCH_DAMAGE_THRESHOLD) then return end

	client:LeaveSequence()

	local seqId = client:LookupSequence(CREMATOR_FLINCH_SEQ)
	if (seqId and seqId > 0) then
		client:ForceSequence(CREMATOR_FLINCH_SEQ, nil, CREMATOR_FLINCH_FREEZE_TIME, false)
	end
end)

-- ============================================================================
-- GRUNT FLINCH
-- ============================================================================

hook.Add("EntityTakeDamage", "ixGruntFlinch", function(client, dmgInfo)
	if (!IsValid(client) or !client:IsPlayer()) then return end
	if (!client:Alive()) then return end

	local character = client:GetCharacter()
	if (!character or character:GetFaction() != FACTION_IRT) then return end

	if (dmgInfo:GetDamage() <= GRUNT_FLINCH_DAMAGE_THRESHOLD) then return end

	client:LeaveSequence()

	local seqName = PLUGIN.GRUNT_FLINCH_SEQUENCES[math.random(1, #PLUGIN.GRUNT_FLINCH_SEQUENCES)]
	local seqId = client:LookupSequence(seqName)
	if (seqId and seqId > 0) then
		client:ForceSequence(seqName, nil, GRUNT_FLINCH_FREEZE_TIME, false)
	end
end)

-- ============================================================================
-- GRUNT DEATH ANIMATION
-- ============================================================================

hook.Add("ShouldSpawnClientRagdoll", "ixGruntDeathAnim", function(client)
	local character = client:GetCharacter()
	if (!character or character:GetFaction() != FACTION_IRT) then return end
	return false
end)

hook.Add("DoPlayerDeath", "ixGruntDeathAnim", function(client, attacker, dmgInfo)
	local character = client:GetCharacter()
	if (!character or character:GetFaction() != FACTION_IRT) then return end

	local seqName = PLUGIN.GRUNT_DEATH_SEQUENCES[math.random(1, #PLUGIN.GRUNT_DEATH_SEQUENCES)]
	local seqId = client:LookupSequence(seqName)
	local duration = (seqId and seqId > 0) and client:SequenceDuration(seqId) or 2

	if (duration <= 0) then duration = 2 end

	client:SetNetVar("gruntDeathAnim", true)

	client:ForceSequence(seqName, function()
		if (IsValid(client)) then
			client:SetNetVar("gruntDeathAnim")
			if (!client:Alive()) then
				client:CreateRagdoll()
			end
		end
	end, duration, false)
end)

hook.Add("PlayerSpawn", "ixGruntDeathAnimCleanup", function(client)
	client:SetNetVar("gruntDeathAnim")
	client:LeaveSequence()
end)

-- ============================================================================
-- LUGGAGE SWEP SYNC + DROP ON SWITCH
-- ============================================================================

local droppingLuggage = {} -- [client] = "pending" | "finalizing"

function PLUGIN:PlayerTick(client)
	if (!client:Alive()) then return end

	local hasLuggageItem = self:HasLuggage(client)
	local hasLuggageSwep = client:HasWeapon("luggage_swep")

	if (hasLuggageItem and !hasLuggageSwep) then
		client:Give("luggage_swep")
		client:SelectWeapon("luggage_swep")
	elseif (!hasLuggageItem and hasLuggageSwep) then
		client:StripWeapon("luggage_swep")
	end
end

function PLUGIN:PlayerSwitchWeapon(client, oldWeapon, newWeapon)
	if (!IsValid(oldWeapon) or !IsValid(newWeapon)) then return end

	local state = droppingLuggage[client]

	if (state == "pending") then
		return true
	end

	if (state == "finalizing") then
		return
	end

	if (oldWeapon:GetClass() != "luggage_swep" or newWeapon:GetClass() == "luggage_swep") then
		return
	end

	local character = client:GetCharacter()
	if (!character) then return end

	local inventory = character:GetInventory()
	local item = inventory:HasItem("luggage")
	if (!item) then return end

	local newClass = newWeapon:GetClass()
	droppingLuggage[client] = "pending"

	client:ForceSequence("d1_t01_luggage_drop", function()
		if (!IsValid(client)) then
			droppingLuggage[client] = nil
			return
		end

		item:Transfer(nil, nil, nil, client)
		client:EmitSound("npc/zombie/foot_slide" .. math.random(1, 3) .. ".wav", 75, math.random(90, 120), 1)

		droppingLuggage[client] = "finalizing"

		local target = client:GetWeapon(newClass)
		if (IsValid(target)) then
			client:SelectWeapon(newClass)
		end

		droppingLuggage[client] = nil
	end, nil, true)

	return true
end

-- ============================================================================
-- GRUNT GRENADE THROW
-- ============================================================================

hook.Add("StartCommand", "ixGruntGrenadeThrow", function(client, cmd)
	if (!IsValid(client) or !client:Alive()) then return end

	local character = client:GetCharacter()
	if (!character or character:GetFaction() != FACTION_IRT) then return end

	if (!cmd:KeyDown(IN_ATTACK)) then return end

	local weapon = client:GetActiveWeapon()
	if (!IsValid(weapon)) then return end

	local holdType = weapon.HoldType or weapon:GetHoldType()
	if (holdType != "grenade" and holdType != "slam") then return end

	if (client.ixGruntGrenadeCooldown and client.ixGruntGrenadeCooldown > CurTime()) then return end

	local seqId = client:LookupSequence(GRUNT_GRENADE_THROW_SEQ)
	local duration = (seqId and seqId > 0) and client:SequenceDuration(seqId) or 1.5

	client:LeaveSequence()
	client:ForceSequence(GRUNT_GRENADE_THROW_SEQ, nil, duration, true)
	client.ixGruntGrenadeCooldown = CurTime() + 2
end)


