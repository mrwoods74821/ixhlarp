local PLUGIN = PLUGIN

-- ============================================================================
-- BUTTON GESTURE
-- ============================================================================

net.Receive("ixButtonGesture", function()
	local client = net.ReadEntity()
	local seqName = net.ReadString()

	if (!IsValid(client)) then return end

	local seqId = client:LookupSequence(seqName)
	if (!seqId or seqId <= 0) then return end

	client:AddVCDSequenceToGestureSlot(GESTURE_SLOT_CUSTOM, seqId, 0, true)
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
		itemModels[entIndex] = ClientsideModel(model, RENDERGROUP_OPAQUE)
		if (IsValid(itemModels[entIndex])) then
			itemModels[entIndex]:SetNoDraw(true)
		end
	end

	local mdl = itemModels[entIndex]
	if (!IsValid(mdl)) then return end

	local bone = client:LookupBone("ValveBiped.Bip01_R_Hand")
	if (!bone) then return end

	local pos, ang = client:GetBonePosition(bone)
	pos = pos + ang:Forward() * 2 + ang:Right() * -3 + ang:Up() * -2
	ang:RotateAroundAxis(ang:Up(), 180)
	ang:RotateAroundAxis(ang:Forward(), 90)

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
