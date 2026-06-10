
ix.inventory.Register("quickslots", 5, 1, true)

// Create quickslots inventory when a character is created
hook.Add("OnCharacterCreated", "ixQuickSlots", function(client, character)
    if (SERVER) then
        ix.inventory.New(character:GetID(), "quickslots", function(inventory)
            character.vars.quickSlots = inventory
        end)
    end
end)

// Find quickslots inventory when player loads character
hook.Add("PlayerLoadedCharacter", "ixQuickSlots", function(client, character, lastChar)
    if (SERVER) then
        // Look for quickslots in character inventories (it's registered as a bag type)
        for k, v in ipairs(character:GetInventory(true)) do
            if (istable(v) and v.vars and v.vars.isBag == "quickslots") then
                character.vars.quickSlots = v
                v:AddReceiver(client)
                return
            end
        end

        // If not found, create a new one
        ix.inventory.New(character:GetID(), "quickslots", function(inventory)
            character.vars.quickSlots = inventory
            inventory:AddReceiver(client)
        end)
    end
end)

// Remove receiver when character is unloaded
hook.Add("PrePlayerLoadedCharacter", "ixQuickSlots", function(client, character, currentChar)
    if (SERVER and IsValid(currentChar)) then
        local quickSlots = currentChar.vars.quickSlots

        if (IsValid(quickSlots)) then
            quickSlots:RemoveReceiver(client)
        end
    end
end)

// Helper function to get quickslots inventory
function ix.char.GetQuickSlots(character)
    if (!character) then
        local client = LocalPlayer()
        character = client:GetCharacter()
    end

    if (character) then
        // Check cached quickSlots first
        if (IsValid(character.vars.quickSlots)) then
            return character.vars.quickSlots
        end

        // Try to find it in character inventories
        for k, v in ipairs(character:GetInventory(true)) do
            if (istable(v) and v.vars and v.vars.isBag == "quickslots") then
                character.vars.quickSlots = v
                return v
            end
        end
    end
end
