local PLUGIN = PLUGIN

PLUGIN.name = "Item Weight"
PLUGIN.author = "dayflare"
PLUGIN.description = "Item and weapon weights affect movement speed, pickup time, and sprint boost eligibility."
PLUGIN.weightEnabled = true

ix.config.Add("weightSpeedPenalty", 2, "Run speed reduction per weight unit carried.", nil, {
	data = {min = 0, max = 10, decimals = 1}, category = "Item Weight"
})

ix.config.Add("weightMaxSpeedPenalty", 60, "Maximum total run speed reduction from weight.", nil, {
	data = {min = 0, max = 150}, category = "Item Weight"
})

-- Heavy weapons: class = weight. These also prevent the sprint boost when held.
local HEAVY_WEAPONS = {
	["tfa_hl2r_357"]            = 4,
	["tfa_weapon_shotgun_hla"]  = 5,
	["tfa_hl2r_crossbow"]       = 6,
	["tfa_hl2r_shotgun"]        = 5,
	["tfa_hl2r_smg1"]           = 5,
	["tfa_suppressor"]          = 5,
	["tfa_ocipr"]               = 6,
	["tfa_heavyshotgun"]        = 6,
	["weapon_csniper_tfa2"]     = 7,
	["tfa_osips"]               = 6,
	["tfa_hl2r_rpg"]            = 8,
	["luggage_swep"]            = 8,
}

-- Items with weight (uniqueID = weight). Extend this or set ITEM.weight on item defs.
local ITEM_WEIGHTS = {
}

local math_min = math.min
local math_max = math.max

function PLUGIN:GetPlayerWeight(client)
	return client:GetLocalVar("weight", 0)
end

function PLUGIN:CalculatePlayerWeight(client)
	local character = client:GetCharacter()
	if (!character) then return 0 end

	local weight = 0

	for _, weapon in ipairs(client:GetWeapons()) do
		local w = HEAVY_WEAPONS[weapon:GetClass()]
		if (w) then
			weight = weight + w
		end
	end

	local inventory = character:GetInventory()
	if (inventory) then
		for _, item in pairs(inventory:GetItems()) do
			local w = ITEM_WEIGHTS[item.uniqueID] or (ix.item.list[item.uniqueID] and ix.item.list[item.uniqueID].weight) or 0
			weight = weight + w
		end
	end

	return weight
end

function PLUGIN:CanSprintBoost(client)
	local weapon = client:GetActiveWeapon()
	if (IsValid(weapon) and HEAVY_WEAPONS[weapon:GetClass()]) then
		return false
	end
end

function PLUGIN:SetupMove(client, mv)
	if (!client:GetCharacter()) then return end
	if (client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local weight = self:GetPlayerWeight(client)
	if (weight <= 0) then return end

	local penalty = math_min(
		weight * ix.config.Get("weightSpeedPenalty", 2),
		ix.config.Get("weightMaxSpeedPenalty", 60)
	)

	if (penalty <= 0) then return end

	-- Subtract from the current cap (set by engine or stamina plugin) so weight
	-- only ever lowers speed, never raises it — even when exhausted.
	local current = mv:GetMaxClientSpeed()
	local floor = ix.config.Get("walkSpeed", 70) * 0.5

	mv:SetMaxClientSpeed(math_max(current - penalty, floor))
end

if (SERVER) then
	local playerMeta = FindMetaTable("Player")
	local basePerformInteraction = playerMeta.PerformInteraction

	if (basePerformInteraction) then
		function playerMeta:PerformInteraction(time, entity, callback)
			local adjusted = hook.Run("AdjustInteractionTime", self, entity, time)
			if (adjusted) then
				time = adjusted
			end

			return basePerformInteraction(self, time, entity, callback)
		end
	end

	function PLUGIN:AdjustInteractionTime(client, entity, time)
		if (!IsValid(client) or !client:GetCharacter()) then return end

		local class = entity:GetClass()
		if (class != "ix_item") then return end

		local itemTable = entity:GetItemTable()
		if (itemTable and itemTable.weight) then
			return itemTable.weight
		end
	end

	function PLUGIN:PostPlayerLoadout(client)
		local uniqueID = "ixWeight" .. client:SteamID()

		timer.Create(uniqueID, 0.5, 0, function()
			if (!IsValid(client)) then
				timer.Remove(uniqueID)
				return
			end

			client:SetLocalVar("weight", self:CalculatePlayerWeight(client))
		end)
	end

	function PLUGIN:PlayerDisconnected(client)
		local uniqueID = "ixWeight" .. client:SteamID()
		timer.Remove(uniqueID)
	end
end
