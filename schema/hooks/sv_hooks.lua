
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
                client:Kill()
            end
        end)
    end
end

-- Track when a character is newly created
function Schema:OnCharacterCreated(client, character)
    client.ixJustCreatedCharacter = true
end

-- Play sound when loading a pre-existing character
function Schema:PlayerLoadedCharacter(client, character, currentChar)
    if not client.ixJustCreatedCharacter then
        net.Start("ixPlayCharacterLoadSound")
        net.Send(client)
    end

    client.ixJustCreatedCharacter = nil
end
