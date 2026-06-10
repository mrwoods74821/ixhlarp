local PLUGIN = PLUGIN

-- ============================================================================
-- CLIENTSIDE LUGGAGE PROP
-- ============================================================================

local LUGGAGE_MODEL = Model("models/props_c17/SuitCase_Passenger_Physics.mdl")
local LUGGAGE_BONE = "ValveBiped.Bip01_R_Hand"
local luggageModels = {}

local function HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end

	local inventory = character:GetInventory()
	if (!inventory) then return false end

	return inventory:HasItem("luggage") != false
end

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
		if (!HasLuggage(client)) then continue end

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
