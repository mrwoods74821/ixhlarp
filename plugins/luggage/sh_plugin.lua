local PLUGIN = PLUGIN

PLUGIN.name = "Luggage"
PLUGIN.description = "Luggage animation overrides and prop attachment for citizen faction."
PLUGIN.author = "Dayflare"

function PLUGIN:HasLuggage(client)
	local character = client:GetCharacter()
	if (!character) then return false end

	local inventory = character:GetInventory()
	if (!inventory) then return false end

	return inventory:HasItem("luggage") != false
end

function PLUGIN:TranslateActivity(client, act)
	local character = client:GetCharacter()
	if (!character) then return end

	if (character:GetFaction() != FACTION_CITIZEN) then return end
	if (!PLUGIN:HasLuggage(client)) then return end
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local modelClass = client.ixAnimModelClass or "player"
	if (modelClass != "citizen_male" and modelClass != "citizen_female") then return end

	local seq = nil

	if (act == ACT_MP_WALK) then
		seq = client:LookupSequence("luggage_walk_all")
	elseif (act == ACT_MP_RUN) then
		seq = client:LookupSequence("luggage_run_all")
	end

	if (seq and seq >= 0) then
		client.CalcSeqOverride = seq
		return act
	end
end

ix.util.Include("cl_plugin.lua")
ix.util.Include("sv_plugin.lua")
