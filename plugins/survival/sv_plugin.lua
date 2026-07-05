util.AddNetworkString("ixSleepWarning")

local PLUGIN = PLUGIN

function PLUGIN:PlayerLoadedCharacter(ply, char, lastChar)
	ply.ixNextSurvivalTick = CurTime() + 30
	ply.ixNextWarningTick = CurTime() + math.random(60, 120)
	ply.ixStarveTicks = 0
	ply.ixDehydrateTicks = 0

	if (ply.ixIsSleeping) then
		self:PlayerStopSleeping(ply)
	end
end

function PLUGIN:Think()
	local curTime = CurTime()

	-- Food Rotting System (runs every 15 seconds)
	if (!self.nextRotCheck or curTime >= self.nextRotCheck) then
		self.nextRotCheck = curTime + 15

		local currentTime = os.time()
		local itemsToRot = {}

		for id, item in pairs(ix.item.instances) do
			if (item.rotDuration and item.uniqueID != "rotten_food") then
				local progress = item:GetData("rotProgress")
				if (!progress) then
					local start = item:GetData("spawnTime")
					if (start) then
						progress = currentTime - start
					else
						progress = 0
					end
					item:SetData("rotProgress", progress)
				end

				-- Calculate dynamic multiplier
				local multiplier = 1.0
				if (item.isMeat and item:GetData("raw", item.defaultRaw)) then
					multiplier = multiplier * 2.0 -- raw meat rots 2x faster
				end

				local invID = item.invID
				if (!invID or invID <= 0) then
					multiplier = multiplier * 2.0 -- ground items rot 2x faster
				end

				-- Accumulate progress
				local newProgress = progress + (15 * multiplier)
				item:SetData("rotProgress", newProgress)

				if (!item.isLiquid and newProgress >= item.rotDuration) then
					table.insert(itemsToRot, item)
				end
			end
		end

		for _, item in ipairs(itemsToRot) do
			local invID = item.invID
			if (invID and invID > 0) then
				local inventory = ix.item.inventories[invID]
				if (inventory) then
					local x, y = item.gridX, item.gridY
					inventory:Remove(item.id)
					inventory:Add("rotten_food", 1, {spawnTime = currentTime}, x, y)
				end
			else
				local entity = item:GetEntity()
				if (IsValid(entity)) then
					local pos = entity:GetPos()
					local ang = entity:GetAngles()

					item:Remove()

					ix.item.Instance(0, "rotten_food", {spawnTime = currentTime}, 0, 0, function(newItem)
						if (newItem) then
							newItem:Spawn(pos, ang)
						end
					end)
				end
			end
		end
	end

	for _, ply in ipairs(player.GetAll()) do
		if (!IsValid(ply) or !ply:Alive() or !ply:GetCharacter()) then continue end

		local char = ply:GetCharacter()

		-- FACTION_IRT is immune to all survival mechanics (decay, damage, warnings)
		if (char:GetFaction() == FACTION_IRT) then continue end
		
		-- 1. General survival stats decline (every 30 seconds)
		if (!ply.ixNextSurvivalTick or curTime >= ply.ixNextSurvivalTick) then
			ply.ixNextSurvivalTick = curTime + 30
			
			local rateMultiplier = 1.0
			if (!ply:IsOnGround()) then
				rateMultiplier = 1.10 -- Jumping is very slightly faster than walking
			else
				local speed = ply:GetVelocity():Length()
				if (speed < 10) then
					rateMultiplier = 0.85 -- Standing still is very slightly slower than walking
				elseif (ply:Crouching()) then
					rateMultiplier = 0.92 -- Crouch walking is very slightly faster than standing
				elseif (ply:IsSprinting()) then
					rateMultiplier = 1.15 -- Running is a very slightly increased rate
				else
					rateMultiplier = 1.00 -- Walking is normal rate
				end
			end

			local hungerLoss = ix.config.Get("hungerLossRate", 0.5) * rateMultiplier
			local thirstLoss = ix.config.Get("thirstLossRate", 0.7) * rateMultiplier
			local sleepLoss = ix.config.Get("sleepLossRate", 0.3) * rateMultiplier
			
			local newHunger, newThirst, newSleep
			if (ply.ixIsSleeping) then
				newHunger = math.Clamp((char:GetHunger() or 100) - (hungerLoss * 0.5), 0, 100)
				newThirst = math.Clamp((char:GetThirst() or 100) - (thirstLoss * 0.5), 0, 100)
				
				local sleepRestore = ix.config.Get("sleepRestoreRate", 5.0)
				newSleep = math.Clamp((char:GetSleep() or 100) + sleepRestore, 0, 100)
			else
				newHunger = math.Clamp((char:GetHunger() or 100) - hungerLoss, 0, 100)
				newThirst = math.Clamp((char:GetThirst() or 100) - thirstLoss, 0, 100)
				newSleep = math.Clamp((char:GetSleep() or 100) - sleepLoss, 0, 100)
			end
			
			char:SetHunger(newHunger)
			char:SetThirst(newThirst)
			char:SetSleep(newSleep)

			if (ply.ixIsSleeping and newSleep >= 100) then
				self:PlayerStopSleeping(ply)
			end
		end

		-- 2. Hunger Damage / Starvation (at zero hunger)
		if (char:GetHunger() == 0) then
			if (!ply.ixNextStarveDamage) then
				ply.ixNextStarveDamage = curTime + 10
				ply.ixStarveTicks = 0
			elseif (curTime >= ply.ixNextStarveDamage) then
				ply.ixStarveTicks = (ply.ixStarveTicks or 0) + 1
				
				local dmg = 2 + (ply.ixStarveTicks - 1) * 1
				local dmgInfo = DamageInfo()
				dmgInfo:SetDamage(dmg)
				dmgInfo:SetDamageType(DMG_GENERIC)
				dmgInfo:SetAttacker(ply)
				dmgInfo:SetInflictor(ply)
				ply:TakeDamageInfo(dmgInfo)
				
				ply:EmitSound("physics/flesh/flesh_bloody_impact_hard1.wav", 60, 95)
				-- ply:Notify("You are starving to death!")
				
				-- Delay between damages gets smaller: 10, 9, 8, 7, 6, 5, 5, 4, 3, 2, 1
				local intervals = {10, 9, 8, 7, 6, 5, 5, 4, 3, 2, 1}
				local delay = intervals[math.min(#intervals, ply.ixStarveTicks + 1)] or 1
				ply.ixNextStarveDamage = curTime + delay
			end
		else
			ply.ixNextStarveDamage = nil
			ply.ixStarveTicks = nil
		end

		-- 3. Thirst Damage / Dehydration (at zero thirst)
		if (char:GetThirst() == 0) then
			if (!ply.ixNextDehydrateDamage) then
				ply.ixNextDehydrateDamage = curTime + 10
				ply.ixDehydrateTicks = 0
			elseif (curTime >= ply.ixNextDehydrateDamage) then
				ply.ixDehydrateTicks = (ply.ixDehydrateTicks or 0) + 1
				
				local dmg = 2 + (ply.ixDehydrateTicks - 1) * 1
				local dmgInfo = DamageInfo()
				dmgInfo:SetDamage(dmg)
				dmgInfo:SetDamageType(DMG_GENERIC)
				dmgInfo:SetAttacker(ply)
				dmgInfo:SetInflictor(ply)
				ply:TakeDamageInfo(dmgInfo)
				
				ply:EmitSound("physics/flesh/flesh_bloody_impact_hard1.wav", 60, 85)
				-- ply:Notify("You are severely dehydrated!")
				
				local intervals = {10, 9, 8, 7, 6, 5, 5, 4, 3, 2, 1}
				local delay = intervals[math.min(#intervals, ply.ixDehydrateTicks + 1)] or 1
				ply.ixNextDehydrateDamage = curTime + delay
			end
		else
			ply.ixNextDehydrateDamage = nil
			ply.ixDehydrateTicks = nil
		end

		-- 4. Sound cues / warning sounds below 50%
		if (!ply.ixNextWarningTick or curTime >= ply.ixNextWarningTick) then
			ply.ixNextWarningTick = curTime + math.random(60, 120)
			
			local hunger = char:GetHunger() or 100
			local thirst = char:GetThirst() or 100
			local sleep = char:GetSleep() or 100
			
			local lowStats = {}
			if (hunger < 50 and hunger > 0) then table.insert(lowStats, "hunger") end
			if (thirst < 50 and thirst > 0) then table.insert(lowStats, "thirst") end
			if (sleep < 50 and sleep > 0) then table.insert(lowStats, "sleep") end
			
			if (#lowStats > 0) then
				local chosen = table.Random(lowStats)
				if (chosen == "hunger") then
					local snd = "needs/hunger_warning_0" .. math.random(1, 4) .. ".mp3"
					ply:EmitSound(snd, 65, 100)
				elseif (chosen == "thirst") then
					local snd = "ambient/voices/cough" .. math.random(1, 4) .. ".wav"
					ply:EmitSound(snd, 65, 100)
			elseif (chosen == "sleep") then
				local model = string.lower(ply:GetModel() or "")
				local isFemale = string.find(model, "female") != nil
				if (isFemale) then
					ply:EmitSound("needs/energy_female_yawn_01.wav", 65, 100)
				else
					ply:EmitSound("needs/energy_male_yawn_0" .. math.random(1, 5) .. ".wav", 65, 100)
				end

				net.Start("ixSleepWarning")
				net.Send(ply)
			end
			end
		end
	end
end

function PLUGIN:PlayerStartSleeping(ply, bed)
	if (ply.ixIsSleeping) then return end

	local char = ply:GetCharacter()
	if (char and (char:GetSleep() or 100) >= 100) then
		ply:Notify("You are already fully rested.")
		return
	end

	ply.ixIsSleeping = true
	ply.ixSleepBed = bed

	ply:EmitSound("foley/bed/bed_enter.wav")
	
	-- Set NetVars so the client knows
	ply:SetNetVar("isSleeping", true)
	ply:SetNetVar("sleepBed", bed)
	
	-- Disable movement
	ply:SetMoveType(MOVETYPE_NONE)
	
	-- Teleport to the middle of the bed, elevated more
	local model = string.lower(bed:GetModel() or "")
	local elevation = 12
	if (string.find(model, "bed.mdl")) then
		elevation = 32
	end
	local pos = bed:GetPos() + bed:GetUp() * elevation
	ply:SetPos(pos)
	
	local angles = bed:GetAngles()
	local model = string.lower(bed:GetModel() or "")
	if (string.find(model, "survival_mattress")) then
		angles.y = angles.y - 90
	elseif (string.find(model, "bed.mdl")) then
		angles.y = angles.y + 90
	end
	ply:SetAngles(angles)
	
	-- Set collision to debris so they don't get stuck/prop-killed
	ply:SetCollisionGroup(COLLISION_GROUP_DEBRIS)
	
	-- Disable collision between player and bed
	local nocollide = constraint.NoCollide(ply, bed, 0, 0)
	ply.ixSleepNoCollide = nocollide
	
	local anims = {
		"resonance_male_male_down01",
		"resonance_male_male_down02",
		"resonance_male_male_down03"
	}
	local anim = table.Random(anims)
	ply.ixSleepAnim = anim
	
	local function playLoop()
		if (!IsValid(ply) or !ply.ixIsSleeping or ply.ixSleepBed != bed) then return end
		ply:ForceSequence(anim, function()
			if (ply.ixIsSleeping and ply.ixSleepBed == bed) then
				playLoop()
			end
		end)
	end
	
	playLoop()
	-- ply:Notify("You are now resting. Press SPACE to get up.")
end

function PLUGIN:PlayerStopSleeping(ply)
	if (!ply.ixIsSleeping) then return end

	ply:EmitSound("foley/bed/bed_exit.wav")

	ply.ixIsSleeping = false
	ply.ixSleepBed = nil
	ply.ixSleepAnim = nil
	
	-- Clear NetVars
	ply:SetNetVar("isSleeping", nil)
	ply:SetNetVar("sleepBed", nil)
	
	if (IsValid(ply.ixSleepNoCollide)) then
		ply.ixSleepNoCollide:Remove()
		ply.ixSleepNoCollide = nil
	end
	
	ply:SetCollisionGroup(COLLISION_GROUP_PLAYER)
	ply:LeaveSequence()
	
	-- ply:Notify("You stood up.")
end

function PLUGIN:KeyPress(ply, key)
	if (key == IN_JUMP) then
		if (ply.ixIsSleeping) then
			self:PlayerStopSleeping(ply)
		end
	end
end

function PLUGIN:PlayerDeath(ply)
	-- Mark for respawn reset so only actual deaths reset stats
	-- (not initial spawn, reconnect, or character switch)
	ply.ixDiedFromDeath = true

	if (ply.ixIsSleeping) then
		self:PlayerStopSleeping(ply)
	end
end

function PLUGIN:PlayerSpawn(ply)
	local char = ply:GetCharacter()

	-- Only reset survival stats after an actual death-respawn.
	-- ix.char.RegisterVar already persists hunger/thirst/sleep per-character
	-- across reconnects and character switches, so we must NOT clobber them
	-- on initial spawn or character-load spawns.
	if (char and ply.ixDiedFromDeath) then
		ply.ixDiedFromDeath = nil

		-- FACTION_IRT does not participate in survival mechanics
		if (char:GetFaction() != FACTION_IRT) then
			char:SetHunger(50)
			char:SetThirst(50)
			char:SetSleep(50)
		end
	end

	ply.ixNextStarveDamage = nil
	ply.ixStarveTicks = nil
	ply.ixNextDehydrateDamage = nil
	ply.ixDehydrateTicks = nil
end

function PLUGIN:PlayerDisconnected(ply)
	if (ply.ixIsSleeping) then
		self:PlayerStopSleeping(ply)
	end
end

function PLUGIN:CharacterVarChanged(char, varName, oldVar, newVar)
	if (varName == "sleep" and newVar >= 100) then
		local ply = char:GetPlayer()
		if (IsValid(ply) and ply.ixIsSleeping) then
			self:PlayerStopSleeping(ply)
		end
	end
end

-- Persist placed beds across server restarts
function PLUGIN:SaveData()
	local data = {}

	for _, entity in ipairs(ents.FindByClass("ix_bed")) do
		data[#data + 1] = {
			pos = entity:GetPos(),
			angles = entity:GetAngles(),
			model = entity:GetModel()
		}
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	for _, v in ipairs(self:GetData() or {}) do
		local entity = ents.Create("ix_bed")
		entity:SetPos(v.pos)
		entity:SetAngles(v.angles)
		entity:SetModel(v.model or "models/props/gg_vietnam/dirty_mattress03.mdl")
		entity:Spawn()
	end
end
