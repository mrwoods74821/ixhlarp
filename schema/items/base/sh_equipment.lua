ITEM.name = "Equipment"
ITEM.description = "An equipment item."
ITEM.category = "Equipment"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.5
ITEM.slot = "key" -- Default equipment slot ("key", "armor", "melee", "secondary", "primary")

ITEM.functions.Equip = {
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
                    local mainInv = char:GetInventory()
                    local fitX, fitY = mainInv:FindEmptySlot(currentItem.width, currentItem.height)
                    if (fitX and fitY) then
                        currentItem:Transfer(mainInv:GetID(), fitX, fitY, client)
                    else
                        client:NotifyLocalized("noSpace")
                        return false
                    end
                end

                item:Transfer(eqInv:GetID(), targetX, 1, client)
                return false
            end
        end

        item:SetData("equip", true)
        if (item.OnEquipped) then
            item:OnEquipped(client)
        end
        return false
    end,
    OnCanRun = function(item)
        local client = item.player
        return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") != true
    end
}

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
        local client = item.player
        return !IsValid(item.entity) and IsValid(client) and item:GetData("equip") == true
    end
}

function ITEM:CanTransfer(oldInventory, newInventory)
    if (newInventory and self:GetData("equip")) then
        return false
    end
    return true
end

function ITEM:OnRemoved()
    if (self:GetData("equip")) then
        local client = self:GetOwner()
        if (IsValid(client) and self.OnUnequipped) then
            self:OnUnequipped(client)
        end
    end
end

function ITEM:OnEquipped(client)
end

function ITEM:OnUnequipped(client)
end
