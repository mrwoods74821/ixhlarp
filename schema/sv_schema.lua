function Schema:OnPlayerFirstJoined(client)
    client:UnLock()
    client:Spawn()
    client:SetNoDraw(true)
    client:SetNotSolid(true)
end

function Schema:PlayerSpawn(client)
    if (!client:GetCharacter()) then
        client:SetNoDraw(true)
        client:SetNotSolid(true)
        client:SetMoveType(MOVETYPE_NOCLIP)
    end
end

function Schema:PostPlayerLoadout(client)
    if (!client:GetCharacter()) then
        client:SetNoDraw(true)
        client:SetNotSolid(true)
        client:SetMoveType(MOVETYPE_NOCLIP)
    end
end
