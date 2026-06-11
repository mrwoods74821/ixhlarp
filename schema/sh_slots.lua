ix.slots = ix.slots or {}

local function GetInventoryPlayer(inventory)
	if (!inventory) then return nil end

	if (inventory.GetOwner) then
		local client = inventory:GetOwner()
		if (IsValid(client)) then return client end
	end

	if (inventory.owner) then
		local char = ix.char.loaded[inventory.owner]
		local client = char and char:GetPlayer()
		if (IsValid(client)) then return client end
	end

	if (inventory.receivers) then
		for client, _ in pairs(inventory.receivers) do
			if (IsValid(client)) then return client end
		end
	end

	if (CLIENT) then
		return LocalPlayer()
	end

	return nil
end

local function GetInventoryCharacter(inventory)
	if (!inventory) then return nil end

	if (inventory.owner) then
		local char = ix.char.loaded[inventory.owner]
		if (char) then return char end
	end

	local client = GetInventoryPlayer(inventory)
	if (IsValid(client)) then
		return client:GetCharacter()
	end

	return nil
end

function ix.slots.IsClothingInventory(inventory)
	if (!inventory) then return false end
	if (inventory.vars and inventory.vars.isBag == "clothing") then return true end
	if (inventory.GetType and inventory:GetType() == "clothing") then return true end

	local char = GetInventoryCharacter(inventory)
	if (char) then
		local clInv = ix.char.GetClothing(char)
		if (clInv and clInv:GetID() == inventory:GetID()) then return true end
	end

	return false
end

function ix.slots.IsEquipmentInventory(inventory)
	if (!inventory) then return false end
	if (inventory.vars and inventory.vars.isBag == "equipment") then return true end
	if (inventory.GetType and inventory:GetType() == "equipment") then return true end

	local char = GetInventoryCharacter(inventory)
	if (char) then
		local eqInv = ix.char.GetEquipment(char)
		if (eqInv and eqInv:GetID() == inventory:GetID()) then return true end
	end

	return false
end

-- Register the custom slot inventories
ix.inventory.Register("clothing", 6, 1, true)
ix.inventory.Register("equipment", 5, 1, true)

-- Slot configurations and mapping
local clothingSlots = {
    [1] = { name = "Head", icon = "icons/icon_headgear.png" },
    [2] = { name = "Face", icon = "icons/icon_head.png" },
    [3] = { name = "Torso", icon = "icons/icon_torso.png" },
    [4] = { name = "Hands", icon = "icons/icon_hands.png" },
    [5] = { name = "Legs", icon = "icons/icon_leggings.png" },
    [6] = { name = "Feet", icon = "icons/icon_feet.png" }
}

local equipmentSlots = {
    [1] = { name = "Key", icon = "mrp/icons/key.png" },
    [2] = { name = "Armor", icon = "mrp/icons/shield.png" },
    [3] = { name = "Melee", icon = "mrp/icons/knife.png" },
    [4] = { name = "Secondary", icon = "mrp/icons/pistol.png" },
    [5] = { name = "Primary", icon = "mrp/icons/rifle.png" }
}

-- Map coordinates to slot names
ix.slots.clothingSlots = clothingSlots
ix.slots.equipmentSlots = equipmentSlots

-- Helper function to check if a character has a suit restricting a specific slot
function ix.slots.IsSlotRestricted(character, slotName, item)
    if (!character) then return false end
    local clInv = ix.char.GetClothing(character)
    if (!clInv) then return false end

    -- Suit always occupies column 3 (torso)
    local torsoItem = clInv:GetItemAt(3, 1)
    if (torsoItem and torsoItem.restrictedSlots) then
        if (torsoItem.uniqueID == "cp_uniform" and item and item.uniqueID == "cp_gas_mask") then
            return false
        end
        if (torsoItem.restrictedSlots[slotName:lower()]) then
            return true, torsoItem:GetName()
        end
    end

    return false
end

-- Map item categories/properties to slot names
function ix.slots.GetItemSlot(item)
    if (item.slot) then
        return item.slot:lower()
    end

    if (item.isWeapon) then
        local category = item.weaponCategory or ""
        category = category:lower()
        if (category == "primary") then
            return "primary"
        elseif (category == "sidearm" or category == "secondary") then
            return "secondary"
        elseif (category == "melee") then
            return "melee"
        end
    end

    if (item.base == "base_outfit" or item.base == "sh_armor_clothes" or item.base == "base_armor_clothes") then
        return "torso"
    end

    return nil
end

-- Get matching slot X coordinate for an item in a bag type
function ix.slots.GetItemSlotX(item, bagType)
    local slot = ix.slots.GetItemSlot(item)
    if (!slot) then return nil end

    if (bagType == "clothing") then
        for x, info in pairs(clothingSlots) do
            if (info.name:lower() == slot) then return x end
        end
    elseif (bagType == "equipment") then
        for x, info in pairs(equipmentSlots) do
            if (info.name:lower() == slot) then return x end
        end
    end

    return nil
end

-- Helper functions to get inventories
function ix.char.GetClothing(character)
    if (!character) then
        local client = LocalPlayer()
        character = client:GetCharacter()
    end

    if (character) then
        if (IsValid(character.vars.clothing)) then
            return character.vars.clothing
        end

        for _, v in ipairs(character:GetInventory(true)) do
            if (istable(v) and v.vars and v.vars.isBag == "clothing") then
                character.vars.clothing = v
                return v
            end
        end
    end
end

function ix.char.GetEquipment(character)
    if (!character) then
        local client = LocalPlayer()
        character = client:GetCharacter()
    end

    if (character) then
        if (IsValid(character.vars.equipment)) then
            return character.vars.equipment
        end

        for _, v in ipairs(character:GetInventory(true)) do
            if (istable(v) and v.vars and v.vars.isBag == "equipment") then
                character.vars.equipment = v
                return v
            end
        end
    end
end

-- Server-side initialization and loading of slots inventories
if (SERVER) then
    hook.Add("OnCharacterCreated", "ixSlotsInit", function(client, character)
        ix.inventory.New(character:GetID(), "clothing", function(inventory)
            inventory.vars = inventory.vars or {}
            inventory.vars.isBag = "clothing"
            character.vars.clothing = inventory
        end)
        ix.inventory.New(character:GetID(), "equipment", function(inventory)
            inventory.vars = inventory.vars or {}
            inventory.vars.isBag = "equipment"
            character.vars.equipment = inventory
        end)
    end)

    hook.Add("PlayerLoadedCharacter", "ixSlotsLoad", function(client, character, lastChar)
        local clothingFound = false
        local equipmentFound = false

        for _, v in ipairs(character:GetInventory(true)) do
            if (istable(v)) then
                v.vars = v.vars or {}
                if (v.vars.isBag == "clothing" or (v.w == 6 and v.h == 1)) then
                    v.vars.isBag = "clothing"
                    character.vars.clothing = v
                    v:AddReceiver(client)
                    clothingFound = true
                elseif (v.vars.isBag == "equipment" or (v.w == 5 and v.h == 1)) then
                    v.vars.isBag = "equipment"
                    character.vars.equipment = v
                    v:AddReceiver(client)
                    equipmentFound = true
                end
            end
        end

        if (!clothingFound) then
            ix.inventory.New(character:GetID(), "clothing", function(inventory)
                inventory.vars = inventory.vars or {}
                inventory.vars.isBag = "clothing"
                character.vars.clothing = inventory
                inventory:AddReceiver(client)
            end)
        end

        if (!equipmentFound) then
            ix.inventory.New(character:GetID(), "equipment", function(inventory)
                inventory.vars = inventory.vars or {}
                inventory.vars.isBag = "equipment"
                character.vars.equipment = inventory
                inventory:AddReceiver(client)
            end)
        end
    end)

    hook.Add("PrePlayerLoadedCharacter", "ixSlotsUnload", function(client, character, currentChar)
        if (IsValid(currentChar)) then
            local clothing = currentChar.vars.clothing
            if (IsValid(clothing)) then
                clothing:RemoveReceiver(client)
            end

            local equipment = currentChar.vars.equipment
            if (IsValid(equipment)) then
                equipment:RemoveReceiver(client)
            end
        end
    end)
end

-- Hook to enforce slot size constraints and item validation
hook.Add("CanTransferItem", "ixSlotsTransfer", function(item, curInv, targetInv)
    if (!targetInv) then return end

    local targetIsSlot = ix.slots.IsClothingInventory(targetInv) or ix.slots.IsEquipmentInventory(targetInv)
    local curIsSlot = curInv and (ix.slots.IsClothingInventory(curInv) or ix.slots.IsEquipmentInventory(curInv))

    if (targetIsSlot) then
        local bagType = ix.slots.IsClothingInventory(targetInv) and "clothing" or "equipment"
        -- Let's check if the item is valid for this slot type
        local itemSlot = ix.slots.GetItemSlot(item)
        if (!itemSlot) then
            return false
        end

        -- Ensure item goes to the exact coordinate matching its slot
        local correctX = ix.slots.GetItemSlotX(item, bagType)
        if (!correctX) then
            return false
        end

        -- Suit restriction checks for clothing
        if (bagType == "clothing") then
            if (itemSlot != "torso") then
                local bRestricted, suitName = ix.slots.IsSlotRestricted(GetInventoryCharacter(targetInv), itemSlot, item)
                if (bRestricted) then
                    local client = GetInventoryPlayer(targetInv)
                    if (SERVER and IsValid(client)) then
                        client:Notify("You cannot equip " .. item:GetName() .. " while wearing " .. suitName .. "!")
                    end
                    return false
                end
            elseif (itemSlot == "torso" and item.restrictedSlots) then
                -- We are equipping a suit! Automatically unequip conflicting items to main inventory.
                for slotX, info in pairs(clothingSlots) do
                    if (item.restrictedSlots[info.name:lower()]) then
                        local occupant = targetInv:GetItemAt(slotX, 1)
                        if (occupant) then
                            if (item.uniqueID == "cp_uniform" and occupant.uniqueID == "cp_gas_mask") then
                                continue
                            end

                            local char = GetInventoryCharacter(targetInv)
                            local mainInv = char:GetInventory()
                            local fitX, fitY = mainInv:FindEmptySlot(occupant.originalWidth or occupant.width, occupant.originalHeight or occupant.height)
                            if (fitX and fitY) then
                                if (SERVER) then
                                    occupant:Transfer(mainInv:GetID(), fitX, fitY, GetInventoryPlayer(targetInv))
                                end
                            else
                                local client = GetInventoryPlayer(targetInv)
                                if (SERVER and IsValid(client)) then
                                    client:Notify("No space in main inventory to unequip conflicting " .. occupant:GetName() .. "!")
                                end
                                return false
                            end
                        end
                    end
                end
            end
        end

        -- Make it 1x1 size inside slots inventory
        if (!item.originalWidth) then
            item.originalWidth = item.width
            item.originalHeight = item.height
        end
        item.width = 1
        item.height = 1
    elseif (curIsSlot and !targetIsSlot) then
        -- Restoring original size when leaving slot inventory
        if (item.originalWidth) then
            item.width = item.originalWidth
            item.height = item.originalHeight
        end
    end
end)

-- Enforce specific slot column coordinates in CanItemFit
local inventoryMeta = ix.meta.inventory
if (inventoryMeta) then
    local originalCanItemFit = inventoryMeta.CanItemFit
    function inventoryMeta:CanItemFit(x, y, w, h, item2)
        local isClothing = ix.slots.IsClothingInventory(self)
        local isEquipment = ix.slots.IsEquipmentInventory(self)
        if (isClothing or isEquipment) then
            local bagType = isClothing and "clothing" or "equipment"
            if (!item2) then return false end

            local correctX = ix.slots.GetItemSlotX(item2, bagType)
            if (x != correctX or y != 1) then
                return false
            end

            -- Suit restriction check for clothing drag preview
            if (bagType == "clothing") then
                local slotName = clothingSlots[x] and clothingSlots[x].name:lower()
                if (slotName) then
                    local bRestricted = ix.slots.IsSlotRestricted(GetInventoryCharacter(self), slotName)
                    if (bRestricted) then
                        return false
                    end
                end
            end

            return true
        end

        return originalCanItemFit(self, x, y, w, h, item2)
    end
end

-- Auto equip/unequip when item moves to/from slot inventories
if (SERVER) then
    hook.Add("InventoryItemAdded", "ixSlotsAutoEquip", function(oldInv, newInv, item)
        local isSlot = ix.slots.IsClothingInventory(newInv) or ix.slots.IsEquipmentInventory(newInv)
        if (isSlot and !item:GetData("equip")) then
            local client = GetInventoryPlayer(newInv)
            if (IsValid(client)) then
                item.player = client
                if (item.isWeapon) then
                    item:Equip(client)
                elseif (isfunction(item.AddOutfit)) then
                    item:AddOutfit(client)
                end
            end
        end
    end)

    hook.Add("CanTransferItem", "ixSlotsAutoUnequipCheck", function(item, curInv, targetInv)
        if (curInv and (ix.slots.IsClothingInventory(curInv) or ix.slots.IsEquipmentInventory(curInv))) then
            local targetIsSlot = targetInv and (ix.slots.IsClothingInventory(targetInv) or ix.slots.IsEquipmentInventory(targetInv))
            if (!targetIsSlot and item:GetData("equip")) then
                local client = GetInventoryPlayer(curInv)
                if (IsValid(client)) then
                    item.player = client
                    if (item.isWeapon) then
                        item:Unequip(client)
                    elseif (isfunction(item.RemoveOutfit)) then
                        item:RemoveOutfit(client)
                    end
                end
            end
        end
    end)
end

-- Override standard Equip/Unequip functions on weapon and outfit items to route them into our custom slots!
hook.Add("InitializedSchema", "ixSlotsInterceptors", function()
    local function IsOutfit(itemTable)
        if (isfunction(itemTable.AddOutfit)) then
            return true
        end
        local base = itemTable.base
        while (base) do
            if (base == "base_outfit" or base == "base_clothing" or base == "base_suit") then
                return true
            end
            local baseTable = ix.item.base[base]
            base = baseTable and baseTable.base
        end
        return false
    end

    local function IsWeapon(itemTable)
        if (itemTable.isWeapon) then
            return true
        end
        local base = itemTable.base
        while (base) do
            if (base == "base_weapons" or base == "base_weapon" or base == "weapons" or base == "weapon") then
                return true
            end
            local baseTable = ix.item.base[base]
            base = baseTable and baseTable.base
        end
        return false
    end

    -- Loop through all registered items to apply interceptors directly
    for uniqueID, itemTable in pairs(ix.item.list) do
        if (CLIENT and itemTable.PaintOver and (IsWeapon(itemTable) or IsOutfit(itemTable))) then
            itemTable.PaintOver = nil
        end

        if (IsWeapon(itemTable)) then
            itemTable.functions.Equip = {
                name = "equip",
                tip = "equipTip",
                icon = "icon16/tick.png",
                OnRun = function(item)
                    local client = item.player
                    local char = client:GetCharacter()
                    local eqInv = ix.char.GetEquipment(char)

                    if (eqInv) then
                        local targetX = ix.slots.GetItemSlotX(item, "equipment")
                        if (targetX) then
                            local currentItem = eqInv:GetItemAt(targetX, 1)
                            if (currentItem) then
                                -- Swap the items! Move current item to player's main inventory.
                                local mainInv = char:GetInventory()
                                local fitX, fitY = mainInv:FindEmptySlot(currentItem.width, currentItem.height)
                                if (fitX and fitY) then
                                    currentItem:Transfer(mainInv:GetID(), fitX, fitY, client)
                                else
                                    client:NotifyLocalized("noSpace")
                                    return false
                                end
                            end

                            -- Transfer weapon to equipment slots
                            item:Transfer(eqInv:GetID(), targetX, 1, client)
                            return false
                        end
                    end

                    item:Equip(client)
                    return false
                end,
                OnCanRun = function(item)
                    local client = item.player
                    return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") != true
                end
            }

            itemTable.functions.EquipUn = {
                name = "unequip",
                tip = "unequipTip",
                icon = "icon16/cross.png",
                OnRun = function(item)
                    local client = item.player
                    local char = client:GetCharacter()
                    local mainInv = char:GetInventory()

                    -- Try to transfer back to main inventory
                    local fitX, fitY = mainInv:FindEmptySlot(item.originalWidth or item.width, item.originalHeight or item.height)
                    if (fitX and fitY) then
                        item:Transfer(mainInv:GetID(), fitX, fitY, client)
                    else
                        client:NotifyLocalized("noSpace")
                    end
                    return false
                end,
                OnCanRun = function(item)
                    local client = item.player
                    return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") == true
                end
            }
        elseif (IsOutfit(itemTable)) then
            itemTable.functions.Equip = {
                name = "equip",
                tip = "equipTip",
                icon = "icon16/tick.png",
                OnRun = function(item)
                    local client = item.player
                    local char = client:GetCharacter()
                    local clInv = ix.char.GetClothing(char)

                    if (clInv) then
                        local targetX = ix.slots.GetItemSlotX(item, "clothing")
                        if (targetX) then
                            local currentItem = clInv:GetItemAt(targetX, 1)
                            if (currentItem) then
                                -- Swap items!
                                local mainInv = char:GetInventory()
                                local fitX, fitY = mainInv:FindEmptySlot(currentItem.width, currentItem.height)
                                if (fitX and fitY) then
                                    currentItem:Transfer(mainInv:GetID(), fitX, fitY, client)
                                else
                                    client:NotifyLocalized("noSpace")
                                    return false
                                end
                            end

                            -- Transfer clothing to clothing slots
                            item:Transfer(clInv:GetID(), targetX, 1, client)
                            return false
                        end
                    end

                    item:AddOutfit(client)
                    return false
                end,
                OnCanRun = function(item)
                    local client = item.player
                    return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") != true
                end
            }

            itemTable.functions.EquipUn = {
                name = "unequip",
                tip = "unequipTip",
                icon = "icon16/cross.png",
                OnRun = function(item)
                    local client = item.player
                    local char = client:GetCharacter()
                    local mainInv = char:GetInventory()

                    local fitX, fitY = mainInv:FindEmptySlot(item.originalWidth or item.width, item.originalHeight or item.height)
                    if (fitX and fitY) then
                        item:Transfer(mainInv:GetID(), fitX, fitY, client)
                    else
                        client:NotifyLocalized("noSpace")
                    end
                    return false
                end,
                OnCanRun = function(item)
                    local client = item.player or (CLIENT and LocalPlayer()) or item:GetOwner()
                    if (IsValid(client)) then
                        local character = client:GetCharacter()
                        if (character) then
                            local factionTable = ix.faction.indices[character:GetFaction()]
                            local isCPF = (factionTable and factionTable.uniqueID == "3_civilprotection") or (FACTION_CPF and character:GetFaction() == FACTION_CPF)
                            if (isCPF) then
                                local isCPItem = item.uniqueID == "cp_uniform" or item.uniqueID == "cp_gas_mask" or 
                                                 string.find(string.lower(item.uniqueID), "cp_") or 
                                                 string.find(string.lower(item.name or ""), "cp") or 
                                                 string.find(string.lower(item.name or ""), "civil protection")
                                if (isCPItem) then
                                    return false
                                end
                            end
                        end
                    end
                    return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") == true
                end
            }
        end
    end
end)

hook.Add("InitializedSchema", "ixSlotsFactionSafetyNet", function()
	for _, faction in ipairs(ix.faction.indices) do
		if (faction.uniqueID != "3_civilprotection") then
			local oldOnTransferred = faction.OnTransferred
			faction.OnTransferred = function(self, character)
				if (oldOnTransferred) then
					oldOnTransferred(self, character)
				end

				-- Force strip CP items upon transferring to non-CP faction
				local client = character:GetPlayer()
				local clInv = ix.char.GetClothing(character)
				local mainInv = character:GetInventory()

				if (clInv) then
					local torsoItem = clInv:GetItemAt(3, 1)
					if (torsoItem and (torsoItem.uniqueID == "cp_uniform" or torsoItem.uniqueID == "cp_gas_mask")) then
						if (IsValid(client)) then
							torsoItem.player = client
							if (isfunction(torsoItem.RemoveOutfit)) then
								torsoItem:RemoveOutfit(client)
							end
						end
						torsoItem:Remove()
					end

					local faceItem = clInv:GetItemAt(2, 1)
					if (faceItem and (faceItem.uniqueID == "cp_uniform" or faceItem.uniqueID == "cp_gas_mask")) then
						if (IsValid(client)) then
							faceItem.player = client
							if (isfunction(faceItem.RemoveOutfit)) then
								faceItem:RemoveOutfit(client)
							end
						end
						faceItem:Remove()
					end
				end

				if (mainInv) then
					for _, item in pairs(mainInv:GetItems()) do
						if (item.uniqueID == "cp_uniform" or item.uniqueID == "cp_gas_mask") then
							item:Remove()
						end
					end
				end
			end
		end
	end
end)

if (SERVER) then
	function ix.slots.EquipCPClothing(character)
		if (!character) then return end

		timer.Simple(0.5, function()
			if (!character) then return end
			local client = character:GetPlayer()
			if (!IsValid(client)) then return end

			local clInv = ix.char.GetClothing(character)
			if (!clInv) then return end

			-- 1. Equip CP Uniform (torso = slot 3)
			local torsoItem = clInv:GetItemAt(3, 1)
			if (torsoItem and torsoItem.uniqueID == "cp_uniform") then
				torsoItem.player = client
				if (!torsoItem:GetData("equip")) then
					torsoItem:SetData("equip", true)
				end
				if (isfunction(torsoItem.AddOutfit)) then
					torsoItem:AddOutfit(client)
				end
			else
				local mainInv = character:GetInventory()
				if (torsoItem) then
					-- If there's some other item, remove it from the slot first
					local fitX, fitY = mainInv:FindEmptySlot(torsoItem.width, torsoItem.height)
					if (fitX and fitY) then
						torsoItem:Transfer(mainInv:GetID(), fitX, fitY, client)
					else
						torsoItem:Remove()
					end
				end

				local foundItem = mainInv:HasItem("cp_uniform")
				if (foundItem) then
					foundItem.player = client
					foundItem:Transfer(clInv:GetID(), 3, 1)
				else
					clInv:Add("cp_uniform", 1, {}, 3, 1)
				end
			end

			-- 2. Equip CP Gas Mask (face = slot 2)
			local faceItem = clInv:GetItemAt(2, 1)
			if (faceItem and faceItem.uniqueID == "cp_gas_mask") then
				faceItem.player = client
				if (!faceItem:GetData("equip")) then
					faceItem:SetData("equip", true)
				end
				if (isfunction(faceItem.AddOutfit)) then
					faceItem:AddOutfit(client)
				end
			else
				local mainInv = character:GetInventory()
				if (faceItem) then
					-- If there's some other item, remove it from the slot first
					local fitX, fitY = mainInv:FindEmptySlot(faceItem.width, faceItem.height)
					if (fitX and fitY) then
						faceItem:Transfer(mainInv:GetID(), fitX, fitY, client)
					else
						faceItem:Remove()
					end
				end

				local foundItem = mainInv:HasItem("cp_gas_mask")
				if (foundItem) then
					foundItem.player = client
					foundItem:Transfer(clInv:GetID(), 2, 1)
				else
					clInv:Add("cp_gas_mask", 1, {}, 2, 1)
				end
			end
		end)
	end

	hook.Add("CharacterVarChanged", "ixCPFClothingFactionTransfer", function(character, key, oldValue, newValue)
		if (key == "faction") then
			local oldFaction = ix.faction.indices[oldValue] or ix.faction.teams[oldValue]
			local newFaction = ix.faction.indices[newValue] or ix.faction.teams[newValue]

			local oldFactionID = oldFaction and oldFaction.uniqueID or tostring(oldValue)
			local newFactionID = newFaction and newFaction.uniqueID or tostring(newValue)

			if (newFactionID == "3_civilprotection") then
				ix.slots.EquipCPClothing(character)
			elseif (oldFactionID == "3_civilprotection" and newFactionID != "3_civilprotection") then
				-- Stripping CP items upon leaving the CP faction
				local client = character:GetPlayer()
				local clInv = ix.char.GetClothing(character)
				local mainInv = character:GetInventory()

				if (clInv) then
					-- 1. Strip Torso (slot 3)
					local torsoItem = clInv:GetItemAt(3, 1)
					if (torsoItem and (torsoItem.uniqueID == "cp_uniform" or torsoItem.uniqueID == "cp_gas_mask")) then
						if (IsValid(client)) then
							torsoItem.player = client
							if (isfunction(torsoItem.RemoveOutfit)) then
								torsoItem:RemoveOutfit(client)
							end
						end
						torsoItem:Remove()
					end

					-- 2. Strip Face (slot 2)
					local faceItem = clInv:GetItemAt(2, 1)
					if (faceItem and (faceItem.uniqueID == "cp_uniform" or faceItem.uniqueID == "cp_gas_mask")) then
						if (IsValid(client)) then
							faceItem.player = client
							if (isfunction(faceItem.RemoveOutfit)) then
								faceItem:RemoveOutfit(client)
							end
						end
						faceItem:Remove()
					end
				end

				if (mainInv) then
					-- Scan and remove any hoarded CP clothing items in the main bag
					for _, item in pairs(mainInv:GetItems()) do
						if (item.uniqueID == "cp_uniform" or item.uniqueID == "cp_gas_mask") then
							item:Remove()
						end
					end
				end
			end
		end
	end)
end

hook.Add("CanTransferItem", "ixCPFClothingRestrictions", function(item, curInv, targetInv)
	local itemID = item.uniqueID
	if (itemID != "cp_uniform" and itemID != "cp_gas_mask") then return end

	-- 1. Check if only CPF can wear CP clothing items
	if (targetInv and ix.slots.IsClothingInventory(targetInv)) then
		local client = GetInventoryPlayer(targetInv)
		if (IsValid(client)) then
			local character = client:GetCharacter()
			if (character and FACTION_CPF and character:GetFaction() != FACTION_CPF) then
				if (SERVER) then
					client:Notify("Only Civil Protection units can wear this gear!")
				end
				return false
			end
		end
	end

	-- 2. Check if CPF players cannot unequip CP clothing items
	if (curInv and ix.slots.IsClothingInventory(curInv)) then
		local client = GetInventoryPlayer(curInv)
		if (IsValid(client)) then
			local character = client:GetCharacter()
			if (character and FACTION_CPF and character:GetFaction() == FACTION_CPF) then
				if (SERVER) then
					client:Notify("As a Civil Protection unit, you cannot unequip your gear!")
				end
				return false
			end
		end
	end
end)

if (CLIENT) then
	hook.Add("CreateItemInteractionMenu", "ixCPFDisableRightClick", function(icon, menu, itemTable)
		if (itemTable) then
			local client = LocalPlayer()
			if (IsValid(client)) then
				local character = client:GetCharacter()
				if (character and FACTION_CPF and character:GetFaction() == FACTION_CPF) then
					local itemID = itemTable.uniqueID
					if (itemID == "cp_uniform" or itemID == "cp_gas_mask") then
						return true
					end
				end
			end
		end
	end)
end

hook.Add("CanPlayerDropItem", "ixCPFDisableDrop", function(client, item)
	if (item) then
		local character = client:GetCharacter()
		if (character and FACTION_CPF and character:GetFaction() == FACTION_CPF) then
			local itemID = item.uniqueID
			if (itemID == "cp_uniform" or itemID == "cp_gas_mask") then
				return false
			end
		end
	end
end)
