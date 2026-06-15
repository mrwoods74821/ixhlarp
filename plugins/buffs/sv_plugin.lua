local PLUGIN = PLUGIN

local parasiteTimers = {}
local bleedingTimers = {}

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

	local damage = dmgInfo:GetDamage()
	local canBuffs = self:CanGetBuffs(target)
	local hasBleeding = self:HasBuff(target, "bleeding")

	if (!canBuffs) then return end

	if (damage >= 20 and !hasBleeding) then
		self:ApplyBuff(target, "bleeding", 9999999999)
	end
end

function PLUGIN:PlayerHurt(ply, attacker, healthRemaining, damageTaken)
	if (!IsValid(ply)) then return end

	local canBuffs = self:CanGetBuffs(ply)
	local hasBleeding = self:HasBuff(ply, "bleeding")

	if (!canBuffs) then return end

	if (healthRemaining < 70 and !hasBleeding) then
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
		self:ApplyBuff(client, "parasites", 9999999999)
	end
end

function PLUGIN:PlayerTick(ply)
	if (!IsValid(ply) or !ply:Alive()) then return end
	if (!self:CanGetBuffs(ply)) then return end

	-- Check if parasite treatment is complete
	if (self:HasBuff(ply, "parasites")) then
		local treatmentEnd = ply:GetNW2Float("parasiteTreatment", 0)
		if (treatmentEnd > 0 and CurTime() >= treatmentEnd) then
			self:RemoveBuff(ply, "parasites")
			ply:SetNW2Float("parasiteTreatment", 0)
			if (ply.Notify) then
				ply:Notify("The parasites have been purged from your system.")
			end
		end
	end

	-- Check if spore treatment is complete
	if (self:HasBuff(ply, "spores")) then
		local treatmentEnd = ply:GetNW2Float("sporeTreatment", 0)
		if (treatmentEnd > 0 and CurTime() >= treatmentEnd) then
			self:RemoveBuff(ply, "spores")
			ply:SetNW2Float("sporeTreatment", 0)
			if (ply.Notify) then
				ply:Notify("The spores have been neutralized.")
			end
		end
	end

	-- Parasite damage (occasional, reduced during treatment)
	if (self:HasBuff(ply, "parasites")) then
		if (!parasiteTimers[ply] or parasiteTimers[ply] < CurTime()) then
			parasiteTimers[ply] = CurTime() + math.random(5, 15)

			local treatmentEnd = ply:GetNW2Float("parasiteTreatment", 0)
			local isTreating = treatmentEnd > CurTime()

			local damage = isTreating and math.random(1, 2) or math.random(1, 5)
			ply:TakeDamage(damage, ply, ply)
			ply:EmitSound("npc/barnacle/neck_snap1.wav", 60, 100)
		end
	end

	-- Bleeding damage and speed (slow, gradually increasing)
	if (self:HasBuff(ply, "bleeding")) then
		if (!bleedingTimers[ply] or bleedingTimers[ply] < CurTime()) then
		local bleedStart = ply:GetNW2Float("bleedStart", 0)
		if (bleedStart == 0) then
				bleedStart = CurTime()
				ply:SetNW2Float("bleedStart", bleedStart)
			end

			local elapsed = CurTime() - bleedStart
			local damage = math.min(1 + math.floor(elapsed / 30), 5) -- +1 damage every 30s, capped at 5
			local interval = math.max(5 - math.floor(elapsed / 60), 2) -- ticks faster over time, min 2s

			ply:TakeDamage(damage, ply, ply)
			bleedingTimers[ply] = CurTime() + interval
		end

		-- Movement speed slowdown (100% -> 40% over 5 minutes)
		local bleedStart = ply:GetNW2Float("bleedStart", 0)
		local elapsed = CurTime() - bleedStart
		local speedMult = math.max(0.4, 1 - (elapsed / 300))

		local baseWalk = ply:GetNW2Float("bleedBaseWalk", 0)
		local baseRun = ply:GetNW2Float("bleedBaseRun", 0)

		if (baseWalk == 0) then
			baseWalk = ply:GetWalkSpeed()
			baseRun = ply:GetRunSpeed()
			ply:SetNW2Float("bleedBaseWalk", baseWalk)
			ply:SetNW2Float("bleedBaseRun", baseRun)
		end

		ply:SetWalkSpeed(math.max(50, baseWalk * speedMult))
		ply:SetRunSpeed(math.max(100, baseRun * speedMult))
	else
		ply:SetNW2Float("bleedStart", 0)

		-- Restore movement speed
		local baseWalk = ply:GetNW2Float("bleedBaseWalk", 0)
		local baseRun = ply:GetNW2Float("bleedBaseRun", 0)
		if (baseWalk > 0) then
			ply:SetWalkSpeed(baseWalk)
			ply:SetRunSpeed(baseRun)
			ply:SetNW2Float("bleedBaseWalk", 0)
			ply:SetNW2Float("bleedBaseRun", 0)
		end
	end

	-- Health-based bleeding check (fallback in case PlayerHurt doesn't fire)
	if (ply:Health() < 70 and !self:HasBuff(ply, "bleeding")) then
		self:ApplyBuff(ply, "bleeding", 9999999999)
	end
end

-- Reliable fallback using Think hook for all players
function PLUGIN:Think()
	for _, ply in ipairs(player.GetAll()) do
		if (!IsValid(ply) or !ply:Alive()) then continue end

		local health = ply:Health()
		local canBuffs = self:CanGetBuffs(ply)
		local hasBleeding = self:HasBuff(ply, "bleeding")

		if (health < 70 and !hasBleeding) then
			if (canBuffs) then
				self:ApplyBuff(ply, "bleeding", 9999999999)
			end
		end
	end
end

function PLUGIN:PlayerDisconnected(ply)
	parasiteTimers[ply] = nil
	bleedingTimers[ply] = nil
end

function PLUGIN:PlayerSpawn(ply)
	if (!IsValid(ply)) then return end

	-- Status effects must NOT persist through death/respawn.
	-- NW2 vars live on the player entity and survive death, so clear them all.
	for buffID, _ in pairs(self.buffs) do
		self:RemoveBuff(ply, buffID)
	end

	-- Clear all buff-related state
	ply:SetNW2Float("bleedStart", 0)
	ply:SetNW2Float("parasiteTreatment", 0)
	ply:SetNW2Float("sporeTreatment", 0)
	ply:SetNW2Float("bleedBaseWalk", 0)
	ply:SetNW2Float("bleedBaseRun", 0)

	-- Clear internal timer/expiry tables
	parasiteTimers[ply] = nil
	bleedingTimers[ply] = nil
	self.buffExpires[ply] = nil
end
