-- Luggage attachment system
local LUGGAGE_MODEL = Model("models/props_c17/SuitCase_Passenger_Physics.mdl")
local LUGGAGE_BONE = "ValveBiped.Bip01_R_Hand"
local luggageModels = luggageModels or {}
-- Tracks players currently in the take animation (item not in inventory yet)
local luggagePending = luggagePending or {}

local function ClientHasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end
	local inventory = character:GetInventory()
	if (!inventory) then return false end
	return inventory:HasItem("luggage") != false
end

local function CreateLuggageModel(client)
	if (IsValid(luggageModels[client])) then return end

	local model = ClientsideModel(LUGGAGE_MODEL, RENDERGROUP_OPAQUE)
	if (!IsValid(model)) then return end

	model:SetNoDraw(true)
	model:SetModel(LUGGAGE_MODEL)
	luggageModels[client] = model
end

local function RemoveLuggageModel(client)
	if (IsValid(luggageModels[client])) then
		luggageModels[client]:Remove()
	end

	luggageModels[client] = nil
end

-- Receive immediate luggage state updates from server
net.Receive("ixLuggageUpdate", function()
	local client = net.ReadEntity()
	local hasLuggage = net.ReadBool()

	if (!IsValid(client)) then return end

	if (hasLuggage) then
		luggagePending[client] = true
		CreateLuggageModel(client)
	else
		luggagePending[client] = nil
		RemoveLuggageModel(client)
	end
end)

-- Receive button gesture from server and play as overlay gesture
net.Receive("ixButtonGesture", function()
	local client = net.ReadEntity()
	local seqName = net.ReadString()

	if (!IsValid(client)) then return end

	local seqId = client:LookupSequence(seqName)

	if (seqId and seqId > 0) then
		client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_CUSTOM, seqId, 0, true)
	end
end)

-- Clean up when a player disconnects
hook.Add("EntityRemoved", "ixLuggageCleanup", function(entity)
	if (entity:IsPlayer()) then
		RemoveLuggageModel(entity)
		luggagePending[entity] = nil
	end
end)

-- Draw luggage models on players each frame
hook.Add("PostDrawTranslucentRenderables", "ixLuggageDraw", function()
	for client, model in pairs(luggageModels) do
		if (!IsValid(client) or !IsValid(model)) then
			RemoveLuggageModel(client)
			continue
		end

		-- Keep the model if player has luggage or is picking up
		if (!ClientHasLuggage(client) and !luggagePending[client]) then
			RemoveLuggageModel(client)
			continue
		end

		-- Don't draw in first person for the local player
		if (client == LocalPlayer() and !LocalPlayer():ShouldDrawLocalPlayer()) then
			continue
		end

		local boneIndex = client:LookupBone(LUGGAGE_BONE)

		if (boneIndex) then
			local matrix = client:GetBoneMatrix(boneIndex)

			if (matrix) then
				local position = matrix:GetTranslation()
				local angles = matrix:GetAngles()

				model:SetPos(position + angles:Forward() * 5 + angles:Right() * 1)

				angles:RotateAroundAxis(angles:Right(), 90)
				model:SetAngles(angles)

				model:DrawModel()
			end
		end
	end
end)

-- Create luggage models for players who already have luggage (on join/reload)
-- Also clears pending state once inventory confirms the item
hook.Add("Think", "ixLuggageThink", function()
	for _, client in ipairs(player.GetAll()) do
		if (ClientHasLuggage(client)) then
			if (!IsValid(luggageModels[client])) then
				CreateLuggageModel(client)
			end
			luggagePending[client] = nil
		end
	end
end)

-- Keep dead IRT (Grunt) players visible while their death animation plays.
-- The ragdoll is delayed until the animation finishes, so without this the
-- player model would vanish on death.
hook.Add("PostDrawOpaqueRenderables", "ixGruntDeathDraw", function()
	for _, client in ipairs(player.GetAll()) do
		if (!client:Alive() and client:GetNetVar("gruntDeathAnim")) then
			client:DrawModel()
		end
	end
end)

-- Grunt firing gesture: plays shoot_smg_gest as a gesture overlay when an IRT
-- player fires an SMG/AR2 weapon. Checked for all players so third-person view
-- shows the gesture on others too.
local GRUNT_FIRE_GESTURE_SEQ = "shoot_smg_gest"

hook.Add("Think", "ixGruntFireGesture", function()
	for _, client in ipairs(player.GetAll()) do
		if (!client:Alive()) then continue end

		local character = client:GetCharacter()
		if (!character) then continue end

		if (character:GetFaction() != FACTION_IRT) then continue end

		if (!client:IsWepRaised()) then continue end

		local weapon = client:GetActiveWeapon()
		if (!IsValid(weapon)) then continue end

		local holdType = weapon.HoldType or weapon:GetHoldType()
		if (holdType != "smg" and holdType != "ar2") then continue end

		if (client:KeyDown(IN_ATTACK)) then
			if (!client.ixGruntLastFire or client.ixGruntLastFire < CurTime()) then
				local seqId = client:LookupSequence(GRUNT_FIRE_GESTURE_SEQ)

				if (seqId and seqId > 0) then
					client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_ATTACK_AND_RELOAD, seqId, 0, true)
				end

				client.ixGruntLastFire = CurTime() + 0.2
			end
		end
	end
end)
