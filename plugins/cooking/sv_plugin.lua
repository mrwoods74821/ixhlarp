local PLUGIN = PLUGIN

util.AddNetworkString("ixCookingStoveOpen")
util.AddNetworkString("ixCookingCampfireOpen")
util.AddNetworkString("ixCookingStoveEjectPropane")
util.AddNetworkString("ixCookingStoveToggle")
util.AddNetworkString("ixCookingCampfireAddWood")
util.AddNetworkString("ixCookingCampfireIgnite")
util.AddNetworkString("ixCookingCookRecipe")
util.AddNetworkString("ixCookingStopCooking")
util.AddNetworkString("ixCookingStoveSetBurnerTarget")
util.AddNetworkString("ixCookingStoveSetOvenTarget")
util.AddNetworkString("ixCookingStoveSlotTool")
util.AddNetworkString("ixCookingStoveCookInSlot")
util.AddNetworkString("ixCookingStoveRetrieveSlot")
util.AddNetworkString("ixCookingStoveActiveAction")
util.AddNetworkString("ixCookingStoveAddOil")
util.AddNetworkString("ixCookingCampfireInstallGrill")
util.AddNetworkString("ixCookingStoveInstallPropane")

-- Helper to find and consume an item from inventory
local function ConsumeItem(client, uniqueID)
	local char = client:GetCharacter()
	if (!char) then return false end
	local inv = char:GetInventory()
	if (!inv) then return false end

	local item = inv:HasItem(uniqueID)
	if (item) then
		item:Remove()
		return true
	end

	return false
end

-- Helper to find and consume a specific raw item (for cook-in-place recipes)
local function ConsumeSpecificItem(client, uniqueID, bRequireRaw)
	local char = client:GetCharacter()
	if (!char) then return false end
	local inv = char:GetInventory()
	if (!inv) then return false end

	local itemTable = ix.item.list[uniqueID]
	local defaultRaw = itemTable and itemTable.defaultRaw or false

	for _, item in pairs(inv:GetItems()) do
		if (item.uniqueID == uniqueID) then
			if (bRequireRaw) then
				local isRaw = item:GetData("raw", defaultRaw)
				if (isRaw) then
					item:Remove()
					return true
				end
			else
				item:Remove()
				return true
			end
		end
	end

	return false
end

-- Refuel Stove
net.Receive("ixCookingStoveEjectPropane", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or (ent:GetClass() != "ix_stove" and ent:GetClass() != "ix_gasoven") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local propaneItem = ent:GetNetVar("propaneItem")
	if (!propaneItem) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	local fuel = propaneItem.fuel or 100
	local ok, err = inv:Add("propane", 1, { fuel = fuel })
	if (ok) then
		ent:SetNetVar("propaneItem", nil)
		ent:SetNetVar("active", false)
		ent:StopSound("ambient/fire/fire_small_loop1.wav")
		ent:EmitSound("physics/metal/metal_barrel_impact_hard6.wav", 65)
	end
end)

-- Add Wood to Campfire
net.Receive("ixCookingCampfireAddWood", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_campfire" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local char = client:GetCharacter()
	local inv = char and char:GetInventory()
	if (!inv) then
		return
	end

	local fuel = ent:GetNetVar("fuel", 0)
	if (fuel >= 100) then
		return
	end

	if (ConsumeItem(client, "wood")) then
		ent:SetNetVar("fuel", math.min(100, fuel + 25))
		ent:EmitSound("physics/wood/wood_box_impact_bullet3.wav", 60)
	end
end)

-- Ignite/Extinguish Campfire
net.Receive("ixCookingCampfireIgnite", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_campfire" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local char = client:GetCharacter()
	local inv = char and char:GetInventory()
	if (!inv) then
		return
	end

	local bActive = ent:GetNetVar("active", false)
	if (bActive) then
		ent:SetNetVar("active", false)
		ent:EmitSound("ambient/fire/gascan_ignite1.wav", 65)
	else
		local fuel = ent:GetNetVar("fuel", 0)
		if (fuel <= 0) then
			return
		end

		if (inv:HasItem("lighter")) then
			ent:SetNetVar("active", true)
			ent:EmitSound("ambient/fire/ignite.wav", 65)
		elseif (inv:HasItem("matches")) then
			if (ConsumeItem(client, "matches")) then
				ent:SetNetVar("active", true)
				ent:EmitSound("ambient/fire/ignite.wav", 65)
			end
		end
	end
end)

-- Ignite/Extinguish Campfire
function PLUGIN:SaveData()
	local data = {}

	for _, ent in ipairs(ents.FindByClass("ix_stove")) do
		data[#data + 1] = {
			class = "ix_stove",
			pos = ent:GetPos(),
			angles = ent:GetAngles(),
			propaneItem = ent:GetNetVar("propaneItem"),
			active = ent:GetNetVar("active", false),
			burnerTemps = ent:GetNetVar("burnerTemps"),
			burnerTargets = ent:GetNetVar("burnerTargets"),
			burnerSettings = ent:GetNetVar("burnerSettings"),
			ovenTemp = ent:GetNetVar("ovenTemp"),
			ovenTarget = ent:GetNetVar("ovenTarget"),
			slots = ent:GetNetVar("slots")
		}
	end

	for _, ent in ipairs(ents.FindByClass("ix_gasoven")) do
		data[#data + 1] = {
			class = "ix_gasoven",
			pos = ent:GetPos(),
			angles = ent:GetAngles(),
			active = ent:GetNetVar("active", false),
			burnerTemps = ent:GetNetVar("burnerTemps"),
			burnerTargets = ent:GetNetVar("burnerTargets"),
			burnerSettings = ent:GetNetVar("burnerSettings"),
			ovenTemp = ent:GetNetVar("ovenTemp"),
			ovenTarget = ent:GetNetVar("ovenTarget"),
			slots = ent:GetNetVar("slots")
		}
	end

	for _, ent in ipairs(ents.FindByClass("ix_campfire")) do
		data[#data + 1] = {
			class = "ix_campfire",
			pos = ent:GetPos(),
			angles = ent:GetAngles(),
			fuel = ent:GetNetVar("fuel", 0),
			active = ent:GetNetVar("active", false),
			temperature = ent:GetNetVar("temperature", 20),
			grillInstalled = ent:GetNetVar("grillInstalled", false),
			slots = ent:GetNetVar("slots")
		}
	end

	self:SetData(data)
end

function PLUGIN:LoadData()
	local data = self:GetData() or {}
 
	if (data) then
		for _, info in ipairs(data) do
			local ent = ents.Create(info.class)
			if (IsValid(ent)) then
				ent:SetPos(info.pos)
				ent:SetAngles(info.angles)
				ent:Spawn()
				if (info.class == "ix_stove" or info.class == "ix_gasoven") then
					ent:SetNetVar("propaneItem", info.propaneItem)
					
					local slots = info.slots
					if (!slots) then
						slots = {}
						for i = 1, 8 do
							slots[i] = {
								recipeID = nil,
								progress = 0,
								perfection = 100,
								tool = nil,
								actionType = nil,
								actionTime = nil,
								actionCount = 0,
								actionTotal = 0,
								hasOil = false
							}
						end
					else
						for i = 1, 8 do
							if (slots[i]) then
								slots[i].hasOil = slots[i].hasOil or false
							end
						end
					end
					ent:SetNetVar("slots", slots)
					ent:SetNetVar("burnerTemps", info.burnerTemps or {20, 20, 20, 20})
					ent:SetNetVar("burnerTargets", info.burnerTargets or {20, 20, 20, 20})
					ent:SetNetVar("burnerSettings", info.burnerSettings or {0, 0, 0, 0})
					ent:SetNetVar("ovenTemp", info.ovenTemp or 20)
					ent:SetNetVar("ovenTarget", info.ovenTarget or 20)
					ent:SetNetVar("active", info.active or false)
				else
				ent:SetNetVar("fuel", info.fuel or 0)
				ent:SetNetVar("active", info.active or false)
				ent:SetNetVar("temperature", info.temperature or 20)
				ent:SetNetVar("grillInstalled", info.grillInstalled or false)
					
					local slots = info.slots
					if (!slots) then
						slots = {}
						for i = 1, 2 do
							slots[i] = {
								recipeID = nil,
								progress = 0,
								perfection = 100,
								tool = nil,
								actionType = nil,
								actionTime = nil,
								actionCount = 0,
								actionTotal = 0,
								hasOil = false
							}
						end
					else
						local newSlots = {}
						for i = 1, 2 do
							newSlots[i] = slots[i] or {
								recipeID = nil,
								progress = 0,
								perfection = 100,
								tool = nil,
								actionType = nil,
								actionTime = nil,
								actionCount = 0,
								actionTotal = 0,
								hasOil = false
							}
							newSlots[i].hasOil = newSlots[i].hasOil or false
						end
						slots = newSlots
					end
					ent:SetNetVar("slots", slots)
				end
			end
		end
	end
end

-- Check if a station is currently cooking and handle temperature/progress
function PLUGIN:Think()
	if ((self.nextThinkTick or 0) < CurTime()) then
		self.nextThinkTick = CurTime() + 1 -- Run every 1s

		-- Check fuel drain timer (every 10 seconds)
		local bFuelTick = false
		if ((self.nextFuelTick or 0) < CurTime()) then
			self.nextFuelTick = CurTime() + 10
			bFuelTick = true
		end

		for _, ent in ipairs(table.Add(ents.FindByClass("ix_stove"), ents.FindByClass("ix_gasoven"))) do
			local slots = ent:GetNetVar("slots")
			if (!slots) then
				slots = {}
				for i = 1, 8 do
					slots[i] = {
						recipeID = nil,
						progress = 0,
						perfection = 100,
						tool = nil,
						actionType = nil,
						actionTime = nil,
						actionCount = 0,
						actionTotal = 0
					}
				end
				ent:SetNetVar("slots", slots)
			end

			local burnerTemps = ent:GetNetVar("burnerTemps", {20, 20, 20, 20})
			local burnerTargets = ent:GetNetVar("burnerTargets", {20, 20, 20, 20})
			local ovenTemp = ent:GetNetVar("ovenTemp", 20)
			local ovenTarget = ent:GetNetVar("ovenTarget", 20)
			local propaneItem = ent:GetNetVar("propaneItem")
			local isGasOven = ent:GetClass() == "ix_gasoven"

			-- Check if stove is pulling gas
			local bAnyActive = false
			for i = 1, 4 do
				if (burnerTargets[i] and burnerTargets[i] > 20) then bAnyActive = true end
			end
			if (ovenTarget and ovenTarget > 20) then bAnyActive = true end

			-- Check if we have propane and fuel (skip for gas oven)
			if (bAnyActive and !isGasOven) then
				if (!propaneItem or (propaneItem.fuel or 0) <= 0) then
					-- No fuel! Force all targets to 20 (Off) and knobs to 0
					burnerTargets = {20, 20, 20, 20}
					ovenTarget = 20
					ent:SetNetVar("burnerTargets", burnerTargets)
					ent:SetNetVar("burnerSettings", {0, 0, 0, 0})
					ent:SetNetVar("ovenTarget", ovenTarget)
					bAnyActive = false
					
					ent:StopSound("ambient/fire/fire_small_loop1.wav")
					ent:EmitSound("ambient/fire/gascan_ignite1.wav", 60)
				end
			end

			-- Propane fuel drain (every 10s, skip for gas oven)
			if (bAnyActive and bFuelTick and propaneItem and !isGasOven) then
				local activeCount = 0
				for i = 1, 4 do
					if (burnerTargets[i] > 20) then activeCount = activeCount + 1 end
				end
				if (ovenTarget > 20) then activeCount = activeCount + 1 end

				local drain = math.max(1, activeCount)
				propaneItem.fuel = math.max(0, (propaneItem.fuel or 100) - drain)
				ent:SetNetVar("propaneItem", propaneItem)

				if (propaneItem.fuel <= 0) then
					burnerTargets = {20, 20, 20, 20}
					ovenTarget = 20
					ent:SetNetVar("burnerTargets", burnerTargets)
					ent:SetNetVar("burnerSettings", {0, 0, 0, 0})
					ent:SetNetVar("ovenTarget", ovenTarget)
					ent:StopSound("ambient/fire/fire_small_loop1.wav")
					ent:EmitSound("ambient/fire/gascan_ignite1.wav", 60)
				end
			end

			-- Update burner temperatures (approaching targets)
			local bBurnerChanged = false
			for i = 1, 4 do
				local cur = burnerTemps[i] or 20
				local tar = burnerTargets[i] or 20
				if (cur != tar) then
					if (cur < tar) then
						burnerTemps[i] = math.Approach(cur, tar, 4)
					else
						burnerTemps[i] = math.Approach(cur, tar, 2)
					end
					bBurnerChanged = true
				end
			end
			if (bBurnerChanged) then
				ent:SetNetVar("burnerTemps", burnerTemps)
			end

			-- Update oven temperature
			if (ovenTemp != ovenTarget) then
				local newOven = ovenTemp
				if (ovenTemp < ovenTarget) then
					newOven = math.Approach(ovenTemp, ovenTarget, 2)
				else
					newOven = math.Approach(ovenTemp, ovenTarget, 1)
				end
				ent:SetNetVar("ovenTemp", math.Round(newOven))
				ovenTemp = math.Round(newOven)
			end

			-- Sync client-side active state
			local bClientActive = ent:GetNetVar("active", false)
			if (bAnyActive != bClientActive) then
				ent:SetNetVar("active", bAnyActive)
				if (bAnyActive) then
					ent:EmitSound("ambient/fire/fire_small_loop1.wav", 55, 100, 1, CHAN_WEAPON)
					ent:EmitSound("ambient/fire/mtov_flame2.wav", 65)
				else
					ent:StopSound("ambient/fire/fire_small_loop1.wav")
					ent:EmitSound("ambient/fire/gascan_ignite1.wav", 65)
				end
			end

			-- Update slots
			local bSlotsChanged = false
			for i = 1, 8 do
				local slot = slots[i]
				if (slot and slot.recipeID) then
					local recipe = nil
					for _, r in ipairs(self.recipes) do
						if (r.uniqueID == slot.recipeID) then
							recipe = r
							break
						end
					end

					if (recipe) then
						local currentTemp = 20
						if (i <= 4) then
							currentTemp = burnerTemps[i] or 20
						else
							currentTemp = ovenTemp or 20
						end

						local optimalTemp = self:GetRecipeOptimalTemp(recipe)
						local preferredTool = self:GetRecipePreferredTool(recipe)

						if (currentTemp > 60) then
							local tempRatio = currentTemp / optimalTemp
							local progressMultiplier = 1

							if (tempRatio < 1) then
								progressMultiplier = math.max(0.1, tempRatio * tempRatio)
							else
								progressMultiplier = tempRatio
							end

							local optimalTime = recipe.cookTime * 60
							local progressRate = (100 / optimalTime) * progressMultiplier
							slot.progress = math.min(200, (slot.progress or 0) + progressRate)

							local hasCorrectTool = (slot.tool == preferredTool)

							if (slot.progress < 130) then
								-- Underheated/still pre-heating slightly affects the food quality
								if (tempRatio < 0.9) then
									slot.perfection = math.max(0, (slot.perfection or 100) - 0.15)
								end

								if (tempRatio >= 0.8 and tempRatio <= 1.15) then
									if (hasCorrectTool) then
										slot.perfection = math.min(100, (slot.perfection or 100) + 0.5)
									else
										slot.perfection = math.max(10, (slot.perfection or 100) - 0.2)
									end
								elseif (tempRatio < 0.8) then
									if (hasCorrectTool) then
										slot.perfection = math.min(100, (slot.perfection or 100) + 0.3)
									else
										slot.perfection = math.max(30, (slot.perfection or 100) - 0.1)
									end
								else
									slot.perfection = math.max(0, (slot.perfection or 100) - 1.5)
								end
							else
								slot.perfection = math.max(0, (slot.perfection or 100) - 2.5)
							end

							local actionType = self:GetRecipeActionType(recipe)
							if (actionType and slot.progress > 15 and slot.progress < 95) then
								if (!slot.actionType) then
									local lastActionTime = slot.lastActionTime or 0
									if (CurTime() - lastActionTime > 20) then
										slot.actionType = actionType
										slot.actionTime = CurTime()
										slot.lastActionTime = CurTime()
										slot.actionTotal = (slot.actionTotal or 0) + 1
									end
								else
									if (CurTime() - slot.actionTime > 8) then
										slot.perfection = math.max(0, (slot.perfection or 100) - 15)
										slot.actionType = nil
										slot.actionTime = nil
									end
								end
							end

							bSlotsChanged = true
						end
					end
				end
			end
			if (bSlotsChanged) then
				ent:SetNetVar("slots", slots)
			end
		end

		-- Update Campfires
		for _, ent in ipairs(ents.FindByClass("ix_campfire")) do
			local active = ent:GetNetVar("active", false)
			local currentTemp = ent:GetNetVar("temperature", 20)

			if (active and bFuelTick) then
				local fuel = ent:GetNetVar("fuel", 0)
				local newFuel = math.max(0, fuel - 2)
				ent:SetNetVar("fuel", newFuel)

				if (newFuel <= 0) then
					ent:SetNetVar("active", false)
					ent:EmitSound("ambient/fire/gascan_ignite1.wav", 65)
				end
			end

			active = ent:GetNetVar("active", false)

			local targetTemp = active and 180 or 20

			local newTemp = currentTemp
			if (currentTemp < targetTemp) then
				newTemp = math.Approach(currentTemp, targetTemp, 10)
			elseif (currentTemp > targetTemp) then
				newTemp = math.Approach(currentTemp, targetTemp, 5)
			end
			if (newTemp != currentTemp) then
				ent:SetNetVar("temperature", math.Round(newTemp))
				currentTemp = math.Round(newTemp)
			end

			-- Update Campfire Slots!
			local slots = ent:GetNetVar("slots")
			if (slots) then
				local bSlotsChanged = false
				for i = 1, 2 do
					local slot = slots[i]
					if (slot and slot.recipeID) then
						local recipe = nil
						for _, r in ipairs(self.recipes) do
							if (r.uniqueID == slot.recipeID) then
								recipe = r
								break
							end
						end

						if (recipe) then
							local optimalTemp = self:GetRecipeOptimalTemp(recipe)
							local preferredTool = self:GetRecipePreferredTool(recipe)

							if (currentTemp > 60) then
								local tempRatio = currentTemp / optimalTemp
								local progressMultiplier = 1

								if (tempRatio < 1) then
									progressMultiplier = math.max(0.1, tempRatio * tempRatio)
								else
									progressMultiplier = tempRatio
								end

								local optimalTime = recipe.cookTime * 60
								local progressRate = (100 / optimalTime) * progressMultiplier
								slot.progress = math.min(200, (slot.progress or 0) + progressRate)

								local hasCorrectTool = (slot.tool == preferredTool)

								if (slot.progress < 130) then
									-- Underheated/still pre-heating slightly affects the food quality
									if (tempRatio < 0.9) then
										slot.perfection = math.max(0, (slot.perfection or 100) - 0.15)
									end

									if (tempRatio >= 0.8 and tempRatio <= 1.15) then
										if (hasCorrectTool) then
											slot.perfection = math.min(100, (slot.perfection or 100) + 0.5)
										else
											slot.perfection = math.max(10, (slot.perfection or 100) - 0.2)
										end
									elseif (tempRatio < 0.8) then
										if (hasCorrectTool) then
											slot.perfection = math.min(100, (slot.perfection or 100) + 0.3)
										else
											slot.perfection = math.max(30, (slot.perfection or 100) - 0.1)
										end
									else
										slot.perfection = math.max(0, (slot.perfection or 100) - 2.5)
									end
								else
									slot.perfection = math.max(0, (slot.perfection or 100) - 2.5)
								end

								local actionType = self:GetRecipeActionType(recipe)
								if (actionType and slot.progress > 15 and slot.progress < 95) then
									if (!slot.actionType) then
										local lastActionTime = slot.lastActionTime or 0
										if (CurTime() - lastActionTime > 20) then
											slot.actionType = actionType
											slot.actionTime = CurTime()
											slot.lastActionTime = CurTime()
											slot.actionTotal = (slot.actionTotal or 0) + 1
										end
									else
										if (CurTime() - slot.actionTime > 8) then
											slot.perfection = math.max(0, (slot.perfection or 100) - 15)
											slot.actionType = nil
											slot.actionTime = nil
										end
									end
								end

								bSlotsChanged = true
							end
						end
					end
				end
				if (bSlotsChanged) then
					ent:SetNetVar("slots", slots)
				end
			end
		end
	end
end

-- Set Burner Temperature Target (Off, Low, Med, High settings)
net.Receive("ixCookingStoveSetBurnerTarget", function(len, client)
	local ent = net.ReadEntity()
	local index = net.ReadUInt(3)
	local setting = net.ReadUInt(3)

	if (!IsValid(ent) or (ent:GetClass() != "ix_stove" and ent:GetClass() != "ix_gasoven") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local burnerSettings = ent:GetNetVar("burnerSettings", {0, 0, 0, 0})
	local burnerTargets = ent:GetNetVar("burnerTargets", {20, 20, 20, 20})

	if (burnerSettings[index]) then
		setting = math.Clamp(setting, 0, 3)
		burnerSettings[index] = setting

		local temps = {20, 100, 180, 220}
		burnerTargets[index] = temps[setting + 1] or 20

		ent:SetNetVar("burnerSettings", burnerSettings)
		ent:SetNetVar("burnerTargets", burnerTargets)
	end
end)

-- Set Oven Temperature Target (Locks if actively baking)
net.Receive("ixCookingStoveSetOvenTarget", function(len, client)
	local ent = net.ReadEntity()
	local target = net.ReadUInt(9)

	if (!IsValid(ent) or (ent:GetClass() != "ix_stove" and ent:GetClass() != "ix_gasoven") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	-- Check if any oven slots (5 to 8) are actively baking
	local slots = ent:GetNetVar("slots", {})
	local bIsBaking = false
	for i = 5, 8 do
		if (slots[i] and slots[i].recipeID) then
			bIsBaking = true
			break
		end
	end

	if (bIsBaking) then
		return
	end

	ent:SetNetVar("ovenTarget", math.Clamp(target, 20, 250))
end)

-- Insert or Eject Cooking Tool from Slot
net.Receive("ixCookingStoveSlotTool", function(len, client)
	local ent = net.ReadEntity()
	local slotID = net.ReadUInt(4)
	local action = net.ReadString()

	local class = IsValid(ent) and ent:GetClass()
	if (!class or (class != "ix_stove" and class != "ix_gasoven" and class != "ix_campfire") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (class == "ix_campfire" and !ent:GetNetVar("grillInstalled")) then
		return
	end

	local slots = ent:GetNetVar("slots")
	if (!slots or !slots[slotID]) then return end

	local slot = slots[slotID]

	if (action == "insert") then
		local toolID = net.ReadString()
		if (slot.tool) then
			return
		end

		-- Enforce slot-cookware restrictions
		if ((class == "ix_stove" or class == "ix_gasoven") and slotID >= 5 and slotID <= 8) then
			if (toolID != "flat_top_pan") then
				return
			end
		else
			if (toolID != "frying_pan" and toolID != "cooking_pot" and toolID != "kettle" and toolID != "coffee_maker") then
				return
			end
		end

		if ((class == "ix_stove" or class == "ix_gasoven") and slotID >= 1 and slotID <= 4) then
			local curPots = 0
			local curFryingPans = 0
			for i = 1, 4 do
				local s = slots[i]
				if (s and s.tool) then
					if (s.tool == "cooking_pot") then
						curPots = curPots + 1
					elseif (s.tool == "frying_pan") then
						curFryingPans = curFryingPans + 1
					end
				end
			end

			if (toolID == "cooking_pot") then
				if (curPots >= 1 or curFryingPans > 2) then
					return
				end
			elseif (toolID == "frying_pan") then
				if (curPots >= 1 and curFryingPans >= 2) then
					return
				end
			end
		end

		local toolItem = inv:HasItem(toolID)
		if (toolItem) then
			toolItem:Remove()
			slot.tool = toolID
			ent:SetNetVar("slots", slots)
			ent:EmitSound("ambient/machines/keyboard5_clicks.wav", 60)
		end
	elseif (action == "eject") then
		local toolID = slot.tool
		if (!toolID) then
			return
		end

		local toolName = ix.item.list[toolID] and ix.item.list[toolID].name or toolID
		local ok, err = inv:Add(toolID, 1)
		if (ok) then
			slot.tool = nil
			slot.hasOil = false
			ent:SetNetVar("slots", slots)
		ent:EmitSound("ambient/machines/keyboard6_clicks.wav", 60)
		ent:EmitSound("ambient/fire/gascan_ignite1.wav", 65)
		end
	end
end)

-- Start Cooking Recipe in Slot
net.Receive("ixCookingStoveCookInSlot", function(len, client)
	local ent = net.ReadEntity()
	local slotID = net.ReadUInt(4)
	local recipeID = net.ReadString()

	local class = IsValid(ent) and ent:GetClass()
	if (!class or (class != "ix_stove" and class != "ix_gasoven" and class != "ix_campfire") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local slots = ent:GetNetVar("slots")
	if (!slots or !slots[slotID]) then return end

	local slot = slots[slotID]
	if (slot.recipeID) then
		return
	end

	if (!slot.tool) then
		return
	end

	local burnerTargets = ent:GetNetVar("burnerTargets", {20, 20, 20, 20})
	local ovenTarget = ent:GetNetVar("ovenTarget", 20)

	if (class == "ix_stove" or class == "ix_gasoven") then
		if (slotID >= 1 and slotID <= 4) then
			if (!burnerTargets[slotID] or burnerTargets[slotID] <= 20) then
				return
			end
		elseif (slotID >= 5 and slotID <= 8) then
			if (!ovenTarget or ovenTarget <= 20) then
				return
			end
		end
	elseif (class == "ix_campfire") then
		if (!ent:GetNetVar("active", false)) then
			return
		end
	end

	local PLUGIN = ix.plugin.Get("cooking")
	local recipe = nil
	for _, r in ipairs(PLUGIN.recipes) do
		if (r.uniqueID == recipeID) then
			recipe = r
			break
		end
	end

	if (!recipe) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (class == "ix_campfire" and !ent:GetNetVar("grillInstalled")) then
		return
	end

	-- Check ingredients
	local inventoryItems = {}
	for _, item in pairs(inv:GetItems()) do
		inventoryItems[item.uniqueID] = (inventoryItems[item.uniqueID] or 0) + 1
	end

	for ingID, amount in pairs(recipe.ingredients) do
		if ((inventoryItems[ingID] or 0) < amount) then
			return
		end
	end

	-- Check oil requirement (Cooking is allowed regardless of oil status; recipes only recommend it)
	--[[
	if (recipe.requiresOil and !slot.hasOil) then
		return
	end
	]]

	local bIsCookInPlace = false
	for ingID, _ in pairs(recipe.ingredients) do
		if (ingID == recipeID) then
			bIsCookInPlace = true
			break
		end
	end

	-- Consume ingredients
	for ingID, amount in pairs(recipe.ingredients) do
		for i = 1, amount do
			local bRequireRaw = (bIsCookInPlace and ingID == recipeID)
			local consumed = ConsumeSpecificItem(client, ingID, bRequireRaw)
			if (!consumed) then
				return
			end
		end
	end

	-- Initialize slot cooking state
	slot.recipeID = recipeID
	slot.progress = 0
	slot.perfection = 100
	slot.actionType = nil
	slot.actionTime = nil
	slot.actionCount = 0
	slot.actionTotal = 0
	slot.lastActionTime = CurTime()
	slot.cookedWithOil = slot.hasOil or false
	slot.hasOil = false

	ent:SetNetVar("slots", slots)
	ent:EmitSound("ambient/fire/gascan_ignite1.wav", 60)
end)

-- Retrieve / Stop Cooking in Slot
net.Receive("ixCookingStoveRetrieveSlot", function(len, client)
	local ent = net.ReadEntity()
	local slotID = net.ReadUInt(4)

	local class = IsValid(ent) and ent:GetClass()
	if (!class or (class != "ix_stove" and class != "ix_gasoven" and class != "ix_campfire") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local slots = ent:GetNetVar("slots")
	if (!slots or !slots[slotID]) then return end

	local slot = slots[slotID]
	if (!slot.recipeID) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (class == "ix_campfire" and !ent:GetNetVar("grillInstalled")) then
		return
	end

	local recipeID = slot.recipeID
	local progress = slot.progress or 0
	local perfection = slot.perfection or 100

	local state = "undercooked"
	if (progress >= 65 and progress <= 95) then
		state = "perfect"
	elseif (progress > 95 and progress <= 130) then
		state = "overcooked"
	elseif (progress > 130) then
		state = "burned"
	end

	local PLUGIN = ix.plugin.Get("cooking")
	local recipe = nil
	for _, r in ipairs(PLUGIN.recipes) do
		if (r.uniqueID == recipeID) then
			recipe = r
			break
		end
	end

	if (!recipe) then
		slot.recipeID = nil
		ent:SetNetVar("slots", slots)
		return
	end

	local cookedWithOil = slot.cookedWithOil or false
	local requiresOil = recipe.requiresOil or false
	local oilStatus = nil

	if (requiresOil and !cookedWithOil) then
		oilStatus = "missing"
	elseif (!requiresOil and cookedWithOil) then
		oilStatus = "excess"
	end

	local bBuffActive = false
	if (state == "perfect" and perfection >= 80) then
		if (requiresOil == cookedWithOil) then
			bBuffActive = true
		end
	end

	local itemData = {
		cookedState = state,
		toolUsed = slot.tool or "none",
		buffActive = bBuffActive,
		oilStatus = oilStatus
	}

	local itemTable = ix.item.list[recipeID]
	if (itemTable and itemTable.isMeat) then
		itemData.raw = false
	end

	local bSuccess, error = inv:Add(recipeID, 1, itemData)
	if (!bSuccess) then
		return
	end

	if (state == "perfect") then
		ent:EmitSound("ambient/levels/canals/windchime2.wav", 60)
	else
		ent:EmitSound("ambient/fire/gascan_ignite1.wav", 60)
	end

	-- Reset slot
	slot.recipeID = nil
	slot.progress = 0
	slot.perfection = 100
	slot.actionType = nil
	slot.actionTime = nil
	slot.actionCount = 0
	slot.actionTotal = 0

	ent:SetNetVar("slots", slots)
end)

-- Active Spatula Action (Flip / Stir / Baste)
net.Receive("ixCookingStoveActiveAction", function(len, client)
	local ent = net.ReadEntity()
	local slotID = net.ReadUInt(4)

	local class = IsValid(ent) and ent:GetClass()
	if (!class or (class != "ix_stove" and class != "ix_gasoven" and class != "ix_campfire") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local slots = ent:GetNetVar("slots")
	if (!slots or !slots[slotID]) then return end

	local slot = slots[slotID]
	if (!slot.recipeID or !slot.actionType) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then
		return
	end

	if (class == "ix_campfire" and !ent:GetNetVar("grillInstalled")) then
		return
	end

	local actionType = slot.actionType
	slot.actionType = nil
	slot.actionTime = nil
	slot.lastActionTime = CurTime()
	slot.actionCount = (slot.actionCount or 0) + 1
	slot.perfection = math.min(100, (slot.perfection or 100) + 15)

	ent:SetNetVar("slots", slots)

	if (actionType == "flip") then
		ent:EmitSound("physics/body/body_medium_impact_soft1.wav", 60, 110)
	elseif (actionType == "stir") then
		ent:EmitSound("ambient/water/sizzle1.wav", 60, 100)
	elseif (actionType == "baste") then
		ent:EmitSound("physics/flesh/flesh_squishy_impact_02.wav", 60, 95)
	end
end)

-- Add Oil to Cookware Slot as Prep
net.Receive("ixCookingStoveAddOil", function(len, client)
	local ent = net.ReadEntity()
	local slotID = net.ReadUInt(4)

	local class = IsValid(ent) and ent:GetClass()
	if (!class or (class != "ix_stove" and class != "ix_gasoven" and class != "ix_campfire") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local slots = ent:GetNetVar("slots")
	if (!slots or !slots[slotID]) then return end

	local slot = slots[slotID]
	if (!slot.tool) then
		return
	end

	if (slot.recipeID) then
		return
	end

	if (slot.hasOil) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (class == "ix_campfire" and !ent:GetNetVar("grillInstalled")) then
		return
	end

	local oilItem = inv:HasItem("oil")
	if (oilItem) then
		oilItem:Remove()
		slot.hasOil = true
		ent:SetNetVar("slots", slots)
		ent:EmitSound("physics/flesh/flesh_squishy_impact_hard1.wav", 65, 110)
	end
end)

-- Install Grill on Campfire
net.Receive("ixCookingCampfireInstallGrill", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_campfire" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	if (ent:GetNetVar("grillInstalled")) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (!inv:HasItem("grill")) then
		return
	end

	if (ConsumeItem(client, "grill")) then
		ent:SetNetVar("grillInstalled", true)
		ent:EmitSound("physics/metal/metal_barrel_impact_hard5.wav", 65)
	end
end)

-- Install Propane on Stove
net.Receive("ixCookingStoveInstallPropane", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or (ent:GetClass() != "ix_stove" and ent:GetClass() != "ix_gasoven") or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local propaneItem = ent:GetNetVar("propaneItem")
	if (propaneItem) then
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	local propane = inv:HasItem("propane")
	if (!propane) then
		return
	end

	local fuel = propane:GetData("fuel", 100)
	if (fuel <= 0) then
		return
	end

	propane:Remove()
	ent:SetNetVar("propaneItem", {
		id = propane.id,
		fuel = fuel
	})
	ent:EmitSound("physics/metal/metal_barrel_impact_hard5.wav", 65)
end)
