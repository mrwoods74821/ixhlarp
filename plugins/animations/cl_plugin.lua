local PLUGIN = PLUGIN

-- ============================================================================
-- DOOR GESTURE
-- ============================================================================

net.Receive("ixDoorGesture", function()
	local client = net.ReadEntity()
	local seqName = net.ReadString()

	if (!IsValid(client)) then return end

	local seqId = client:LookupSequence(seqName)
	if (!seqId or seqId <= 0) then return end

	client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_CUSTOM, seqId, 0, true)
end)

-- ============================================================================
-- BUTTON GESTURE
-- ============================================================================

net.Receive("ixButtonGesture", function()
	local client = net.ReadEntity()
	local seqName = net.ReadString()

	if (!IsValid(client)) then return end

	local seqId = client:LookupSequence(seqName)
	if (!seqId or seqId <= 0) then return end

	-- Suppress sounds from the embedded animation events for this gesture
	local duration = client:SequenceDuration(seqId)
	if (duration > 0) then
		client.ixSuppressButtonSound = CurTime() + duration
		client.ixButtonGestureEnd = CurTime() + duration
	end

	client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_CUSTOM, seqId, 0, true)
end)

hook.Add("EntityEmitSound", "ixSuppressButtonGesture", function(data)
	local ent = data.Entity
	if (!IsValid(ent) or !ent:IsPlayer()) then return end

	if (ent.ixSuppressButtonSound and ent.ixSuppressButtonSound > CurTime()) then
		return false
	end
end)

hook.Add("Think", "ixButtonGestureCancel", function()
	local curTime = CurTime()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end
		if (!client.ixButtonGestureEnd or curTime >= client.ixButtonGestureEnd) then continue end

		if (client:GetVelocity():Length2D() > 10) then
			client:AnimResetGestureSlot(GESTURE_SLOT_CUSTOM)
			client.ixButtonGestureEnd = nil
		end
	end
end)

-- ============================================================================
-- GRUNT DEATH DRAW
-- ============================================================================

hook.Add("PostDrawOpaqueRenderables", "ixGruntDeathDraw", function()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or client:Alive()) then continue end
		if (!client:GetNetVar("gruntDeathAnim")) then continue end

		local character = client:GetCharacter()
		if (!character or character:GetFaction() != FACTION_IRT) then continue end

		if (!client:GetNoDraw()) then
			client:DrawModel()
		end
	end
end)

-- ============================================================================
-- GRUNT FIRE GESTURE
-- ============================================================================

local GRUNT_FIRE_GESTURE_SEQ = "shoot_smg_gest"

hook.Add("Think", "ixGruntFireGesture", function()
	local curTime = CurTime()

	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end

		local character = client:GetCharacter()
		if (!character or character:GetFaction() != FACTION_IRT) then continue end

		if (!client:IsWepRaised()) then continue end

		local weapon = client:GetActiveWeapon()
		if (!IsValid(weapon)) then continue end

		local holdType = weapon.HoldType or weapon:GetHoldType()
		if (holdType != "smg" and holdType != "ar2") then continue end

		if (client:KeyDown(IN_ATTACK)) then
			if (!client.ixGruntLastFire or client.ixGruntLastFire < curTime) then
				local seqId = client:LookupSequence(GRUNT_FIRE_GESTURE_SEQ)
				if (seqId and seqId > 0) then
					client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_ATTACK_AND_RELOAD, seqId, 0, true)
				end
				client.ixGruntLastFire = curTime + 0.2
			end
		end
	end
end)

-- ============================================================================
-- ITEM ANIMATION MODELS
-- ============================================================================

local itemModels = {}

-- Robust right-hand bone lookup for various player models
local RIGHT_HAND_BONES = {
	"ValveBiped.Bip01_R_Hand",
	"Bip01_R_Hand",
	"ValveBiped.Bip01_R_Hand",
	"hand_r",
	"Hand_R"
}

local function GetRightHandBone(client)
	for _, boneName in ipairs(RIGHT_HAND_BONES) do
		local bone = client:LookupBone(boneName)
		if (bone and bone > 0) then
			return bone
		end
	end
	return nil
end

local function GetHandPosition(client, bone)
	local pos, ang = client:GetBonePosition(bone)
	if (pos and ang) then
		return pos, ang
	end
	
	local matrix = client:GetBoneMatrix(bone)
	if (matrix) then
		return matrix:GetTranslation(), matrix:GetAngles()
	end
	
	return nil, nil
end

hook.Add("PostPlayerDraw", "ixItemAnimModel", function(client)
	if (!IsValid(client) or !client:Alive()) then return end

	local animEnd = client:GetNW2Float("itemAnimEnd", 0)
	local model = client:GetNW2String("itemAnimModel", "")
	local entIndex = client:EntIndex()

	if (animEnd <= CurTime() or model == "") then
		if (IsValid(itemModels[entIndex])) then
			itemModels[entIndex]:Remove()
			itemModels[entIndex] = nil
		end
		return
	end

	if (!IsValid(itemModels[entIndex])) then
		-- Only try to create the model once per animation cycle
		if (itemModels[entIndex] == nil) then
			itemModels[entIndex] = ClientsideModel(model, RENDERGROUP_OPAQUE)
			if (IsValid(itemModels[entIndex])) then
				itemModels[entIndex]:SetNoDraw(true)
			else
				itemModels[entIndex] = false -- mark as failed so we don't retry
			end
		end
	end

	local mdl = itemModels[entIndex]
	if (!IsValid(mdl)) then return end

	local bone = GetRightHandBone(client)
	if (!bone) then return end

	local pos, ang = GetHandPosition(client, bone)
	if (!pos or !ang) then return end

	pos = pos + ang:Forward() * 3 + ang:Right() * 0.5 + ang:Up() * 0.5
	ang:RotateAroundAxis(ang:Up(), 90)
	ang:RotateAroundAxis(ang:Forward(), 180)

	mdl:SetPos(pos)
	mdl:SetAngles(ang)
	mdl:DrawModel()
end)

hook.Add("EntityRemoved", "ixItemAnimCleanup", function(ent)
	if (!ent:IsPlayer()) then return end
	local entIndex = ent:EntIndex()
	if (IsValid(itemModels[entIndex])) then
		itemModels[entIndex]:Remove()
		itemModels[entIndex] = nil
	end
end)

-- ============================================================================
-- LUGGAGE PROP DRAWING
-- ============================================================================

local LUGGAGE_MODEL = Model("models/props_c17/SuitCase_Passenger_Physics.mdl")
local LUGGAGE_BONE = "ValveBiped.Bip01_R_Hand"
local luggageModels = {}

local function RemoveLuggageModel(client)
	if (luggageModels[client]) then
		if (IsValid(luggageModels[client])) then
			luggageModels[client]:Remove()
		end
		luggageModels[client] = nil
	end
end

hook.Add("EntityRemoved", "ixLuggageCleanup", function(entity)
	if (entity:IsPlayer()) then
		RemoveLuggageModel(entity)
	end
end)

hook.Add("PostDrawTranslucentRenderables", "ixLuggageDraw", function()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end
		if (!PLUGIN:HasLuggage(client)) then continue end

		local modelClass = client.ixAnimModelClass or "player"
		if (modelClass != "citizen_male" and modelClass != "citizen_female") then continue end

		-- Don't draw in first person for the local player
		if (client == LocalPlayer() and !LocalPlayer():ShouldDrawLocalPlayer()) then
			continue
		end

		local bone = client:LookupBone(LUGGAGE_BONE)
		if (!bone) then continue end

		local matrix = client:GetBoneMatrix(bone)
		if (!matrix) then continue end

		local pos = matrix:GetTranslation()
		local ang = matrix:GetAngles()

		if (!IsValid(luggageModels[client])) then
			luggageModels[client] = ClientsideModel(LUGGAGE_MODEL)
			luggageModels[client]:SetNoDraw(true)
		end

		-- Position with the same offset as the original
		luggageModels[client]:SetPos(pos + ang:Forward() * 5 + ang:Right() * 1)
		ang:RotateAroundAxis(ang:Right(), 90)
		luggageModels[client]:SetAngles(ang)
		luggageModels[client]:DrawModel()
	end
end)

-- ============================================================================
-- LUGGAGE CARRY GESTURES (overlay on top of base animation)
-- ============================================================================

local LUGGAGE_GESTURE_SLOT = GESTURE_SLOT_VCD
local luggageStates = {} -- [client] = true when walk gesture is active

local function ClearLuggageGesture(client)
	if (luggageStates[client]) then
		client:AnimResetGestureSlot(LUGGAGE_GESTURE_SLOT)
		luggageStates[client] = nil
	end
end

local function PlayLuggageGesture(client)
	local seqId = client:LookupSequence("layer_luggage_walk")
	if (seqId and seqId > 0) then
		client:AddVCDSequenceToGestureSlot(LUGGAGE_GESTURE_SLOT, seqId, 0, false)
		luggageStates[client] = true
	end
end

hook.Add("Think", "ixLuggageGesture", function()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end

		if (!PLUGIN:HasLuggage(client)) then
			ClearLuggageGesture(client)
			continue
		end

		local modelClass = client.ixAnimModelClass or "player"
		if (modelClass != "citizen_male" and modelClass != "citizen_female") then
			ClearLuggageGesture(client)
			continue
		end

		if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then
			ClearLuggageGesture(client)
			continue
		end

		if (client:GetNetVar("forcedSequence")) then
			ClearLuggageGesture(client)
			continue
		end

		local animEnd = client:GetNW2Float("itemAnimEnd", 0)
		if (animEnd > CurTime()) then
			ClearLuggageGesture(client)
			continue
		end

		local vel = client:GetVelocity():Length2D()
		local desired = (vel > 10 and !client:KeyDown(IN_SPEED))

		if (desired and !luggageStates[client]) then
			PlayLuggageGesture(client)
		elseif (!desired and luggageStates[client]) then
			ClearLuggageGesture(client)
		end
	end
end)

hook.Add("EntityRemoved", "ixLuggageGestureCleanup", function(entity)
	if (entity:IsPlayer()) then
		ClearLuggageGesture(entity)
	end
end)

-- ============================================================================
-- LADDER CLIMB GESTURES (overlay on top of base animation)
-- ============================================================================

local LADDER_GESTURE_SLOT = GESTURE_SLOT_SWIM
local ladderStates = {} -- [client] = sequence name currently playing

local function ClearLadderGesture(client)
	if (ladderStates[client]) then
		client:AnimResetGestureSlot(LADDER_GESTURE_SLOT)
		ladderStates[client] = nil
	end
end

hook.Add("Think", "ixLadderGesture", function()
	for _, client in ipairs(player.GetAll()) do
		if (!IsValid(client) or !client:Alive()) then continue end

		if (client:GetMoveType() != MOVETYPE_LADDER) then
			ClearLadderGesture(client)
			continue
		end

		if (client:GetNetVar("forcedSequence")) then
			ClearLadderGesture(client)
			continue
		end

		local velZ = client:GetVelocity().z
		local seqName

		if (velZ > 10) then
			seqName = "ladder_ascend"
		elseif (velZ < -10) then
			seqName = "ladder_descend"
		else
			seqName = "ladder_idle"
		end

		if (ladderStates[client] != seqName) then
			local seqId = client:LookupSequence(seqName)
			if (seqId and seqId > 0) then
				client:AddVCDSequenceToGestureSlot(LADDER_GESTURE_SLOT, seqId, 0, false)
				ladderStates[client] = seqName
			end
		end
	end
end)

hook.Add("EntityRemoved", "ixLadderGestureCleanup", function(entity)
	if (entity:IsPlayer()) then
		ClearLadderGesture(entity)
	end
end)
