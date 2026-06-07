PLUGIN.name = "Animations"
PLUGIN.description = "Luggage attachment system, luggage animation overrides, and item pickup animations."
PLUGIN.author = "TankNut & Dayflare"

-- Luggage animation sequences
local LUGGAGE_IDLE_SEQ = "d1_t01_luggage_idle"
local LUGGAGE_WALK_SEQ = "luggage_walk_all"

-- Helper to check if a player has luggage in their inventory
local function HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end
	local inventory = character:GetInventory()
	if (!inventory) then return false end
	return inventory:HasItem("luggage") != false
end

-- Override animations when carrying luggage
function PLUGIN:TranslateActivity(client, act)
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

if (SERVER) then
	-- Network strings
	util.AddNetworkString("ixLuggageUpdate")
	util.AddNetworkString("ixButtonGesture")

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

		-- Freeze player for 1 second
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
end

if (CLIENT) then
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
				-- Item is now in inventory, no longer pending
				luggagePending[client] = nil
			end
		end
	end)
end
