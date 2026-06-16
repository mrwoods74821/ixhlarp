local ITEM = ITEM

ITEM.name = "Medical Base"
ITEM.description = "A medical item for treating injuries."
ITEM.category = "Medical"
ITEM.model = "models/props_junk/garbage_bag001a.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 0.3
ITEM.noBusiness = true
ITEM.isMedical = true

ITEM.functions.Equip = {
    name = "Equip",
    tip = "Equip this medical item.",
    icon = "icon16/briefcase.png",
    OnRun = function(item)
        local client = item.player
        if (!IsValid(client)) then return false end
        
        if (client:HasWeapon(item.class)) then
            client:StripWeapon(item.class)
        end
        
        local weapon = client:Give(item.class)
        if (IsValid(weapon)) then
            client:SelectWeapon(weapon:GetClass())
            item:SetData("equipped", true)
        end
        
        return false
    end,
    OnCanRun = function(item)
        return !IsValid(item.entity) and !item:GetData("equipped", false)
    end
}

ITEM.functions.Unequip = {
    name = "Unequip",
    tip = "Unequip this medical item.",
    icon = "icon16/briefcase.png",
    OnRun = function(item)
        local client = item.player
        if (!IsValid(client)) then return false end
        
        if (item.class) then
            client:StripWeapon(item.class)
        end
        item:SetData("equipped", false)
        
        return false
    end,
    OnCanRun = function(item)
        return !IsValid(item.entity) and item:GetData("equipped", false)
    end
}

function ITEM:CanTransfer(oldInventory, newInventory)
    if (self:GetData("equipped")) then
        if (SERVER) then
            local client = self.player
            if (IsValid(client) and self.class) then
                client:StripWeapon(self.class)
            end
        end
        self:SetData("equipped", false)
    end
    return true
end
