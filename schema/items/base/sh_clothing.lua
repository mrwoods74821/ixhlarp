ITEM.base = "base_outfit"
ITEM.name = "Clothing"
ITEM.description = "A piece of clothing."
ITEM.category = "Clothing"
ITEM.width = 1
ITEM.height = 1
ITEM.slot = "torso" -- Default slot

-- List of standard Willard Networks bodygroup mappings based on slot
local slotBodygroups = {
    head = { name = "headwear", value = 1 },
    face = { name = "mask", value = 1 },
    torso = { name = "torso", value = 1 },
    hands = { name = "hands", value = 1 },
    legs = { name = "legs", value = 1 },
    feet = { name = "feet", value = 1 }
}

-- Override AddOutfit to handle standard WN citizen bodygroups dynamically
function ITEM:AddOutfit(client)
    local character = client:GetCharacter()
    self:SetData("equip", true)

    -- Retrieve and apply bodygroups
    local groups = self:GetData("groups", {})
    if (!table.IsEmpty(groups)) then
        for k, v in pairs(groups) do
            client:SetBodygroup(k, v)
        end
    else
        -- If item has explicit bodyGroups defined
        if (istable(self.bodyGroups)) then
            for k, v in pairs(self.bodyGroups) do
                local index = client:FindBodygroupByName(k)
                if (index > -1) then
                    client:SetBodygroup(index, v)
                end
            end
        else
            -- Auto detect and apply standard WN bodygroup based on slot
            local slot = self.slot and self.slot:lower() or "torso"
            local bgInfo = slotBodygroups[slot]
            if (bgInfo) then
                local index = client:FindBodygroupByName(bgInfo.name)
                if (index > -1) then
                    -- Save old bodygroup index so we can restore it on unequip
                    local oldGroups = character:GetData("oldGroups" .. self.uniqueID, {})
                    oldGroups[index] = client:GetBodygroup(index)
                    character:SetData("oldGroups" .. self.uniqueID, oldGroups)

                    client:SetBodygroup(index, self.bodyGroupIndex or bgInfo.value)
                end
            end
        end
    end

    if (istable(self.attribBoosts)) then
        for k, v in pairs(self.attribBoosts) do
            character:AddBoost(self.uniqueID, k, v)
        end
    end

    client:SetupHands()
    self:OnEquipped()
end

-- Override RemoveOutfit to restore original bodygroups cleanly
function ITEM:RemoveOutfit(client)
    local character = client:GetCharacter()
    self:SetData("equip", false)

    -- Save current bodygroups to item if modified
    local groups = {}
    for i = 0, (client:GetNumBodyGroups() - 1) do
        local bodygroup = client:GetBodygroup(i)
        if (bodygroup > 0) then
            groups[i] = bodygroup
        end
    end
    if (!table.IsEmpty(groups)) then
        self:SetData("groups", groups)
    end

    -- Restore saved character bodygroups prior to equipping this item
    if (character) then
        local oldGroups = character:GetData("oldGroups" .. self.uniqueID, {})
        if (!table.IsEmpty(oldGroups)) then
            for index, val in pairs(oldGroups) do
                client:SetBodygroup(index, val)
            end
            character:SetData("oldGroups" .. self.uniqueID, nil)
        else
            -- If no old group saved, reset the matching bodygroup to 0
            local slot = self.slot and self.slot:lower() or "torso"
            local bgInfo = slotBodygroups[slot]
            if (bgInfo) then
                local index = client:FindBodygroupByName(bgInfo.name)
                if (index > -1) then
                    client:SetBodygroup(index, 0)
                end
            end
        end
    end

    if (istable(self.attribBoosts)) then
        for k, _ in pairs(self.attribBoosts) do
            character:RemoveBoost(self.uniqueID, k)
        end
    end

    client:SetupHands()
    self:OnUnequipped()
end

ITEM.functions.EquipUn = {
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
