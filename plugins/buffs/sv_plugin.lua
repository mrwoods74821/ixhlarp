local PLUGIN = PLUGIN

local parasiteTimers = {}

function PLUGIN:EntityTakeDamage(target, dmgInfo)
	if (!IsValid(target) or !target:IsPlayer()) then return end
	if (!self:CanGetBuffs(target)) then return end

	local damage = dmgInfo:GetDamage()
	if (damage > 20 and !self:HasBuff(target, "bleeding")) then
		self:ApplyBuff(target, "bleeding", 9999999999) -- infinite (until manually removed)
	end
end

function PLUGIN:PlayerItemConsumed(client, item)
	if (!IsValid(client) or !item) then return end
	if (!self:CanGetBuffs(client)) then return end

	local chance = 0
	local reason = ""

	-- Check for rotten food
	if (item.rotDuration and item:GetCondition() <= 0) then
		chance = 60
		reason = "rotten"
	end

	-- Check for raw meat
	if (item.isMeat) then
		local isRaw = item:GetData("raw", item.defaultRaw)
		if (isRaw) then
			chance = 45
			reason = "raw"
		end
	end

	-- Check for undercooked
	local cookedState = item:GetData("cookedState")
	if (cookedState == "undercooked") then
		chance = 30
		reason = "undercooked"
	end

	if (chance > 0 and math.random(1, 100) <= chance) then
		self:ApplyBuff(client, "parasites", 300) -- 5 minutes
	end
end

function PLUGIN:PlayerTick(ply)
	if (!IsValid(ply) or !ply:Alive()) then return end
	if (!self:CanGetBuffs(ply)) then return end

	-- Parasite damage (occasional)
	if (self:HasBuff(ply, "parasites")) then
		if (!parasiteTimers[ply] or parasiteTimers[ply] < CurTime()) then
			parasiteTimers[ply] = CurTime() + math.random(5, 15)

			local damage = math.random(1, 5)
			ply:TakeDamage(damage, ply, ply)
			ply:EmitSound("npc/barnacle/neck_snap1.wav", 60, 100)
		end
	end
end

function PLUGIN:PlayerDisconnected(ply)
	parasiteTimers[ply] = nil
end
