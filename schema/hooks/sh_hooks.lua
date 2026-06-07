function Schema:CanDrive(client, entity)
	return false
end

function Schema:CanPlayerUseBusiness()
    return false
end

function Schema:PlayerBindPress(client, bind, pressed)
    if (bind:find("+zoom") and pressed) then
        return true
    end
end

function Schema:OnReloaded()
    if ( SERVER ) then
        if ( ( nextserverRefresh or 0 ) <= CurTime() ) then
            ix.log.AddRaw("Server has been refreshed!")

            for k, v in pairs(player.GetAll()) do
                v:ChatNotify("Server has been refreshed!")
                v:ConCommand("play", "ui/hls_hint.wav")
            end

            nextserverRefresh = CurTime() + 1
        end
    end

    if ( CLIENT ) then
        if ( ( nextclientRefresh or 0 ) <= CurTime() ) then
            MsgN("Client has been refreshed!")

            if (IsValid(LocalPlayer())) then
                LocalPlayer():ChatNotify("Client has been refreshed!")
            end

            surface.PlaySound("ui/hls_hint.wav")

            nextclientRefresh = CurTime() + 1
        end
    end
end
