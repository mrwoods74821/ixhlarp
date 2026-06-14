local ITEM = ITEM

ITEM.name = "Medical Base"
ITEM.description = "A medical item for treating injuries."
ITEM.category = "Medical"
ITEM.model = "models/props_junk/garbage_bag001a.mdl"
ITEM.width = 1
ITEM.height = 1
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
        
        local animPlugin = ix and ix.plugin and ix.plugin.Get and ix.plugin.Get("animations")
        if (animPlugin and animPlugin.PlayItemAnimation) then
            animPlugin:PlayItemAnimation(client, item, 5)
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
        
        client:StripWeapon(item.class)
        item:SetData("equipped", false)
        
        return false
    end,
    OnCanRun = function(item)
        return !IsValid(item.entity) and item:GetData("equipped", false)
    end
}

function ITEM:CanTransfer(oldInventory, newInventory)
    if (newInventory and self:GetData("equipped")) then
        return false
    end
    return true
end
