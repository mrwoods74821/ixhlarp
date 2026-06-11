local PLUGIN = PLUGIN

function PLUGIN:PlayerLoadedCharacter(ply, char, lastChar)
	ply.ixNextSurvivalTick = CurTime() + 30
	ply.ixNextWarningTick = CurTime() + math.random(60, 120)
	ply.ixStarveTicks = 0
	ply.ixDehydrateTicks = 0
end

function PLUGIN:Think()
	local curTime = CurTime()
	for _, ply in ipairs(player.GetAll()) do
		if (!IsValid(ply) or !ply:Alive() or !ply:GetCharacter()) then continue end
		
		local char = ply:GetCharacter()
		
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
			
			local newHunger = math.Clamp((char:GetHunger() or 100) - hungerLoss, 0, 100)
			local newThirst = math.Clamp((char:GetThirst() or 100) - thirstLoss, 0, 100)
			local newSleep = math.Clamp((char:GetSleep() or 100) - sleepLoss, 0, 100)
			
			char:SetHunger(newHunger)
			char:SetThirst(newThirst)
			char:SetSleep(newSleep)
		end

		-- 2. Hunger Damage / Starvation (at zero hunger)
		if (char:GetHunger() == 0) then
			if (!ply.ixNextStarveDamage) then
				ply.ixNextStarveDamage = curTime + 10
				ply.ixStarveTicks = 0
			elseif (curTime >= ply.ixNextStarveDamage) then
				ply.ixStarveTicks = (ply.ixStarveTicks or 0) + 1
				
				-- Damage starts at 5 and increases over time
				local dmg = 5 + (ply.ixStarveTicks - 1) * 3
				local dmgInfo = DamageInfo()
				dmgInfo:SetDamage(dmg)
				dmgInfo:SetDamageType(DMG_GENERIC)
				dmgInfo:SetAttacker(ply)
				dmgInfo:SetInflictor(ply)
				ply:TakeDamageInfo(dmgInfo)
				
				ply:EmitSound("physics/flesh/flesh_bloody_impact_hard1.wav", 60, 95)
				ply:Notify("You are starving to death!")
				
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
				
				-- Damage starts at 5 and increases over time
				local dmg = 5 + (ply.ixDehydrateTicks - 1) * 3
				local dmgInfo = DamageInfo()
				dmgInfo:SetDamage(dmg)
				dmgInfo:SetDamageType(DMG_GENERIC)
				dmgInfo:SetAttacker(ply)
				dmgInfo:SetInflictor(ply)
				ply:TakeDamageInfo(dmgInfo)
				
				ply:EmitSound("physics/flesh/flesh_bloody_impact_hard1.wav", 60, 85)
				ply:Notify("You are severely dehydrated!")
				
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
				end
			end
		end
	end
end
