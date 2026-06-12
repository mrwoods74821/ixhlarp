local PLUGIN = PLUGIN

util.AddNetworkString("ixCookingStoveOpen")
util.AddNetworkString("ixCookingCampfireOpen")
util.AddNetworkString("ixCookingStoveRefuel")
util.AddNetworkString("ixCookingStoveToggle")
util.AddNetworkString("ixCookingCampfireAddWood")
util.AddNetworkString("ixCookingCampfireIgnite")
util.AddNetworkString("ixCookingCookRecipe")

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

-- Stow/Unstow Stove logic
net.Receive("ixCookingStoveToggle", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_stove" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local bActive = ent:GetNetVar("active", false)
	if (bActive) then
		ent:SetNetVar("active", false)
		ent:EmitSound("ambient/fire/mtv_fire_extinguish_01.wav", 60)
	else
		local fuel = ent:GetNetVar("fuel", 0)
		if (fuel <= 0) then
			client:Notify("The stove has no gas fuel!")
			return
		end
		ent:SetNetVar("active", true)
		ent:EmitSound("ambient/fire/ignite.wav", 60)
		ent:EmitSound("ambient/fire/fire_small_loop1.wav", 55, 100, 1, CHAN_WEAPON)
	end
end)

-- Refuel Stove
net.Receive("ixCookingStoveRefuel", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_stove" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local fuel = ent:GetNetVar("fuel", 0)
	if (fuel >= 100) then
		client:Notify("The stove's gas reservoir is already full!")
		return
	end

	if (ConsumeItem(client, "propane_tank")) then
		ent:SetNetVar("fuel", math.min(100, fuel + 50))
		ent:EmitSound("ambient/machines/gas_leak_loop1.wav", 60, 120)
		timer.Simple(1.5, function()
			if (IsValid(ent)) then
				ent:StopSound("ambient/machines/gas_leak_loop1.wav")
			end
		end)
		client:Notify("You refueled the stove with a Propane Canister.")
	else
		client:Notify("You need a Propane Canister in your inventory to refuel!")
	end
end)

-- Add Wood to Campfire
net.Receive("ixCookingCampfireAddWood", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_campfire" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local fuel = ent:GetNetVar("fuel", 0)
	if (fuel >= 100) then
		client:Notify("The campfire is fully piled with wood!")
		return
	end

	if (ConsumeItem(client, "firewood")) then
		ent:SetNetVar("fuel", math.min(100, fuel + 25))
		ent:EmitSound("physics/wood/wood_box_impact_bullet3.wav", 60)
		client:Notify("You added firewood to the campfire.")
	else
		client:Notify("You need Firewood in your inventory!")
	end
end)

-- Ignite/Extinguish Campfire
net.Receive("ixCookingCampfireIgnite", function(len, client)
	local ent = net.ReadEntity()
	if (!IsValid(ent) or ent:GetClass() != "ix_campfire" or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	local bActive = ent:GetNetVar("active", false)
	if (bActive) then
		ent:SetNetVar("active", false)
		ent:EmitSound("ambient/fire/mtv_fire_extinguish_01.wav", 65)
	else
		local fuel = ent:GetNetVar("fuel", 0)
		if (fuel <= 0) then
			client:Notify("The campfire has no wood fuel!")
			return
		end

		if (ConsumeItem(client, "matches")) then
			ent:SetNetVar("active", true)
			ent:EmitSound("ambient/fire/ignite.wav", 65)
		else
			client:Notify("You need a Box of Matches in your inventory to ignite the campfire!")
		end
	end
end)

-- Entity Think: Consume fuel over time if active
function PLUGIN:Think()
	if ((self.nextFuelTick or 0) < CurTime()) then
		self.nextFuelTick = CurTime() + 10 -- Tick every 10s

		for _, ent in ipairs(ents.FindByClass("ix_stove")) do
			if (ent:GetNetVar("active", false)) then
				local fuel = ent:GetNetVar("fuel", 0)
				local newFuel = math.max(0, fuel - 1)
				ent:SetNetVar("fuel", newFuel)
				if (newFuel <= 0) then
					ent:SetNetVar("active", false)
					ent:EmitSound("ambient/fire/mtv_fire_extinguish_01.wav", 60)
				end
			end
		end

		for _, ent in ipairs(ents.FindByClass("ix_campfire")) do
			if (ent:GetNetVar("active", false)) then
				local fuel = ent:GetNetVar("fuel", 0)
				local newFuel = math.max(0, fuel - 2) -- Campfires burn faster
				ent:SetNetVar("fuel", newFuel)
				if (newFuel <= 0) then
					ent:SetNetVar("active", false)
					ent:EmitSound("ambient/fire/mtv_fire_extinguish_01.wav", 65)
				end
			end
		end
	end
end

-- Save/Restore Cookers Data
function PLUGIN:SaveData()
	local data = {}

	for _, ent in ipairs(ents.FindByClass("ix_stove")) do
		data[#data + 1] = {
			class = "ix_stove",
			pos = ent:GetPos(),
			angles = ent:GetAngles(),
			fuel = ent:GetNetVar("fuel", 0),
			active = ent:GetNetVar("active", false)
		}
	end

	for _, ent in ipairs(ents.FindByClass("ix_campfire")) do
		data[#data + 1] = {
			class = "ix_campfire",
			pos = ent:GetPos(),
			angles = ent:GetAngles(),
			fuel = ent:GetNetVar("fuel", 0),
			active = ent:GetNetVar("active", false)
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
				ent:SetNetVar("fuel", info.fuel or 0)
				ent:SetNetVar("active", info.active or false)
			end
		end
	end
end

-- Cook Recipe
net.Receive("ixCookingCookRecipe", function(len, client)
	local ent = net.ReadEntity()
	local recipeID = net.ReadString()

	if (!IsValid(ent) or ent:GetPos():DistToSqr(client:GetPos()) > 10000) then
		return
	end

	if (!ent:GetNetVar("active", false)) then
		client:Notify("The cooking station is not active!")
		return
	end

	local PLUGIN = ix.plugin.Get("cooking")
	if (!PLUGIN or !PLUGIN.recipes) then
		return
	end

	local recipe = nil
	for _, r in ipairs(PLUGIN.recipes) do
		if (r.uniqueID == recipeID) then
			recipe = r
			break
		end
	end

	if (!recipe) then
		client:Notify("Invalid recipe!")
		return
	end

	local char = client:GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	-- Check if player has all ingredients
	local inventoryItems = {}
	for _, item in pairs(inv:GetItems()) do
		inventoryItems[item.uniqueID] = (inventoryItems[item.uniqueID] or 0) + 1
	end

	for ingID, amount in pairs(recipe.ingredients) do
		if ((inventoryItems[ingID] or 0) < amount) then
			client:Notify("You don't have all the required ingredients!")
			return
		end
	end

	-- Determine if this is a cook-in-place recipe (output == one of the ingredients)
	local bIsCookInPlace = false
	for ingID, _ in pairs(recipe.ingredients) do
		if (ingID == recipe.uniqueID) then
			bIsCookInPlace = true
			break
		end
	end

	-- Consume ingredients
	for ingID, amount in pairs(recipe.ingredients) do
		for i = 1, amount do
			local bRequireRaw = (bIsCookInPlace and ingID == recipe.uniqueID)
			local consumed = ConsumeSpecificItem(client, ingID, bRequireRaw)
			if (!consumed) then
				client:Notify("Failed to consume ingredients!")
				return
			end
		end
	end

	-- Spawn the output item
	local itemData = {}
	local outputID = recipe.output or recipe.uniqueID
	local itemTable = ix.item.list[outputID]
	if (itemTable and itemTable.isMeat) then
		itemData.raw = false
	end

	local bSuccess, error = inv:Add(outputID, 1, itemData)
	if (!bSuccess) then
		client:Notify("Failed to add the cooked item to your inventory!")
		return
	end

	client:Notify("You cooked " .. recipe.name .. "!")
	ent:EmitSound("ambient/fire/ignite.wav", 60)
end)
