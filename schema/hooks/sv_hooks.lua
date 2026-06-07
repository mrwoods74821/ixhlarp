function Schema:PlayerSpray()
    return false
end

function Schema:PlayerSpawnRagdoll(ply)
    return ply:IsAdmin()
end

function Schema:PlayerSpawnSENT(ply)
    return ply:IsAdmin()
end

function Schema:PlayerSpawnSWEP(ply)
    return ply:IsAdmin()
end

function Schema:PlayerSpawnVehicle(ply)
    return ply:IsAdmin()
end

hook.Add("PostPlayerLoadout", "StripKeys_PostPlayerLoadout_FromPlugin", function(ply)
    timer.Simple(0.1, function()
        if IsValid(ply) and ply:IsPlayer() then
            if ply:HasWeapon("ix_keys") then
                ply:StripWeapon("ix_keys")
            end
        end
    end)
end)

-- Network string for notifying client about current character deletion
util.AddNetworkString("ixCurrentCharDeleted")

-- Network string for character load sound
util.AddNetworkString("ixPlayCharacterLoadSound")

-- Handle character deletion for currently active character
function Schema:PreCharacterDeleted(client, character)
    -- Check if this is the player's current character
    local currentChar = client:GetCharacter()
    if currentChar and currentChar:GetID() == character:GetID() then
        -- Notify the client BEFORE killing them so they can set the flag
        net.Start("ixCurrentCharDeleted")
        net.Send(client)
        
        -- Small delay to ensure the network message is received before death
        timer.Simple(0.1, function()
            if IsValid(client) and client:Alive() then
                -- Kill the player visibly (not silent) so other players see the death
                -- This maintains immersion as the player doesn't just disappear
                client:Kill()
            end
        end)
        
        -- The framework will handle sending them back to character menu
        -- via KillSilent and spawn logic after this hook
    end
end

-- Track when a character is newly created
function Schema:OnCharacterCreated(client, character)
    -- Mark this character as newly created so we don't play the sound
    client.ixJustCreatedCharacter = true
end

-- Play sound when loading a pre-existing character
function Schema:PlayerLoadedCharacter(client, character, currentChar)
    -- If this is NOT a newly created character, play the sound
    if not client.ixJustCreatedCharacter then
        net.Start("ixPlayCharacterLoadSound")
        net.Send(client)
    end
    
    -- Clear the flag for next time
    client.ixJustCreatedCharacter = nil
end
