local PLUGIN = PLUGIN

PLUGIN.name = "Turning"
PLUGIN.description = "Adds support for playermodels playing turning animations."
PLUGIN.author = "TankNut"

local support = {
    metrocop = true,
    overwatch = true,
    citizen_male = true,
    citizen_female = true
}

local whitelist = {
    [ACT_MP_STAND_IDLE] = true,
    [ACT_MP_CROUCH_IDLE] = true
}

function PLUGIN:TranslateActivity(client, act)
    local modelClass = client.ixAnimModelClass or "player"

    if not support[modelClass] or not whitelist[act] then
        return
    end

    client.NextTurn = client.NextTurn or 0

    local diff = math.NormalizeAngle(client:GetRenderAngles().y - client:EyeAngles().y)

    if math.abs(diff) >= 45 and client.NextTurn <= CurTime() then
        local gesture = diff > 0 and ACT_GESTURE_TURN_RIGHT90 or ACT_GESTURE_TURN_LEFT90

        if client:IsWepRaised() and gesture == ACT_GESTURE_TURN_LEFT90 then
            gesture = ACT_GESTURE_TURN_LEFT45
        end

        client:AnimRestartGesture(GESTURE_SLOT_CUSTOM, gesture, true)

        client.NextTurn = CurTime() + client:SequenceDuration(client:SelectWeightedSequence(gesture))

        if CLIENT then
            PLUGIN:PlayTurnFoley(client)
        end
    end
end

if CLIENT then
    local foleySounds = {
        cloth = {},
        parka = {},
        gear_rattle = {}
    }

    local function buildFoleySounds()
        local files = file.Find("sound/borealalyph/foley/*.wav", "GAME")
        for _, f in ipairs(files) do
            local lower = string.lower(f)
            if lower:find("cloth", 1, true) then
                table.insert(foleySounds.cloth, "borealalyph/foley/" .. f)
            elseif lower:find("parka", 1, true) then
                table.insert(foleySounds.parka, "borealalyph/foley/" .. f)
            elseif lower:find("gear_rattle", 1, true) then
                table.insert(foleySounds.gear_rattle, "borealalyph/foley/" .. f)
            end
        end
    end

    local function getFoleyType(client)
        local character = client:GetCharacter()
        if not character then return nil end

        local faction = character:GetFaction()

        if faction == FACTION_CITIZEN or faction == FACTION_SECURITYCOUNCIL then
            return "cloth"
        elseif faction == FACTION_CPF or faction == FACTION_IRT then
            return "parka"
        elseif faction == FACTION_VORTIGAUNT then
            return nil
        end

        return nil
    end

    function PLUGIN:PlayTurnFoley(client)
        local foleyType = getFoleyType(client)
        if not foleyType then return end

        local pool = foleySounds[foleyType]
        if not pool or #pool == 0 then
            return
        end

        local snd = pool[math.random(#pool)]
        EmitSound(snd, client:GetPos(), client:EntIndex(), CHAN_AUTO, 0.35)
    end

    buildFoleySounds()
end