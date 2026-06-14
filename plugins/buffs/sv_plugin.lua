local PLUGIN = PLUGIN

local parasiteTimers = {}

-- Parasite chance modifiers for specific raw food items (higher = more dangerous)
local parasiteChances = {
	-- Extremely high risk (raw organ/human meat)
	["headcrab_gland"] = 70,
	["human_meat"] = 65,
	
	-- High risk (alien/exotic raw meat)
	["alien_meat"] = 60,
	["cat_meat"] = 55,
	
	-- Moderate risk (common raw meats)
	["leach"] = 45,
	["headcrab_steak"] = 40,
	
	-- Default for any other raw meat not listed
	["_defaultRaw"] = 35,
	
	-- Rotten food (any item)
	["_rotten"] = 60,
	
	-- Undercooked food
	["_undercooked"] = 30,
}

function PLUGIN:EntityTakeDamage(target, dmgInfo)
	if (!IsValid(target) or !target:IsPlayer()) then return end
	if (!self:CanGetBuffs(target)) then return end

	local damage = dmgInfo:GetDamage()
	if (damage >= 20 and !self:HasBuff(target, "bleeding")) then
		self:ApplyBuff(target, "bleeding", 9999999999) -- infinite (until manually removed)
	end
end

function PLUGIN:PlayerHurt(ply, attacker, healthRemaining, damageTaken)
	if (!IsValid(ply)) then return end
	if (!self:CanGetBuffs(ply)) then return end

	-- Start bleeding if health drops below 70
	if (healthRemaining < 70 and !self:HasBuff(ply, "bleeding")) then
		self:ApplyBuff(ply, "bleeding", 9999999999)
	end
end

function PLUGIN:PlayerItemConsumed(client, item)
	if (!IsValid(client) or !item) then return end
	if (!self:CanGetBuffs(client)) then return end

	local chance = 0
	local reason = ""

	-- Check for rotten food (highest priority)
	if (item.rotDuration and item:GetCondition() <= 0) then
		chance = parasiteChances._rotten
		reason = "rotten"
	end

	-- Check for raw meat - varies by item type
	if (item.isMeat) then
		local isRaw = item:GetData("raw", item.defaultRaw)
		if (isRaw) then
			local itemChance = parasiteChances[item.uniqueID] or parasiteChances._defaultRaw
			if (itemChance > chance) then
				chance = itemChance
				reason = "raw"
			end
		end
	end

	-- Check for undercooked
	local cookedState = item:GetData("cookedState")
	if (cookedState == "undercooked") then
		if (parasiteChances._undercooked > chance) then
			chance = parasiteChances._undercooked
			reason = "undercooked"
		end
	end

	-- Check for dirty water (30% chance of parasites)
	if (item.uniqueID == "dirty_water") then
		local dirtyChance = 30
		if (dirtyChance > chance) then
			chance = dirtyChance
			reason = "dirty_water"
		end
	end

	if (chance > 0 and math.random(1, 100) <= chance) then
		self:ApplyBuff(client, "parasites", 300) -- 5 minutes
	end
end

function PLUGIN:PlayerTick(ply)
	if (!IsValid(ply) or !ply:Alive()) then return end
	if (!self:CanGetBuffs(ply)) then return end

	-- Check if parasite treatment is complete
	if (self:HasBuff(ply, "parasites")) then
		local treatmentEnd = ply:GetNetVar("parasiteTreatment", 0)
		if (treatmentEnd > 0 and CurTime() >= treatmentEnd) then
			self:RemoveBuff(ply, "parasites")
			ply:SetNetVar("parasiteTreatment", 0)
			ply:Notify("The parasites have been purged from your system.")
		end
	end

	-- Check if spore treatment is complete
	if (self:HasBuff(ply, "spores")) then
		local treatmentEnd = ply:GetNetVar("sporeTreatment", 0)
		if (treatmentEnd > 0 and CurTime() >= treatmentEnd) then
			self:RemoveBuff(ply, "spores")
			ply:SetNetVar("sporeTreatment", 0)
			ply:Notify("The spores have been neutralized.")
		end
	end

	-- Parasite damage (occasional, reduced during treatment)
	if (self:HasBuff(ply, "parasites")) then
		if (!parasiteTimers[ply] or parasiteTimers[ply] < CurTime()) then
			parasiteTimers[ply] = CurTime() + math.random(5, 15)

			local treatmentEnd = ply:GetNetVar("parasiteTreatment", 0)
			local isTreating = treatmentEnd > CurTime()

			local damage = isTreating and math.random(1, 2) or math.random(1, 5)
			ply:TakeDamage(damage, ply, ply)
			ply:EmitSound("npc/barnacle/neck_snap1.wav", 60, 100)
		end
	end
end

function PLUGIN:PlayerDisconnected(ply)
	parasiteTimers[ply] = nil
end
