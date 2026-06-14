local PLUGIN = PLUGIN

PLUGIN.name = "Footsteps"
PLUGIN.description = "Rewrites and improves on Source's handling of footsteps."
PLUGIN.author = "Dayflare"

ix.config.Add("footstepVolumeMultiplier", 1, "A volume multiplier to use for footsteps.", nil, {
    data = {min = 0, max = 2, decimals = 1},
    category = "Footsteps",
})

ix.config.Add("silentCrouching", false, "Whether crouching is perfectly silent.", nil, {
    category = "Footsteps"
})

ix.config.Add("silentWalking", false, "Whether alt-walking is perfectly silent.", nil, {
    category = "Footsteps"
})

ix.config.Add("allowPersonalFootstepVolume", true, "Whether people can change the volume of their own footsteps.", nil, {
    category = "Footsteps"
})

ix.option.Add("footstepVolume", ix.type.number, 1, {
    min = 0.1,
    max = 2,
    decimals = 1,
    category = "footsteps"
})

ix.lang.AddTable("english", {
    footsteps = "Footsteps",
    optFootstepVolume = "Own footstep volume",
    optdFootstepVolume = "Changes the volume of your own footsteps, does not work if disabled by the server."
})

function PLUGIN:PlayerFootstep(client)
    return true
end

function PLUGIN:EntityEmitSound(info)
    -- It's an ugly way of doing it but short of recompiling all of the HL2 models you're not gonna be able to prevent their baked-in sounds from playing.
    if IsValid(info.Entity) and info.Entity:IsPlayer() and not IsEmittingPlayerStep and info.OriginalSoundName:find("step") then
        return false
    end
end

if CLIENT then
    local FOOTSTEP_ROOT_CANDIDATES = {
        "ixhlarp/footsteps"
    }

    local surfaceToFolder = {
        cardboard = "cardboard",
        carpet = "carpet",
        concrete = "concrete",
        concrete_block = "concrete",
        dirt = "earth",
        mud = "earth",
        gravel = "concrete gritty",
        rock = "concrete gritty",
        foliage = "leaves",
        grass = "leaves",
        tile = "marble",
        ceiling_tile = "marble",
        chainlink = "metal",
        combine_metal = "metal",
        metal = "metal",
        metal_barrel = "metal",
        metal_bouncy = "metal",
        metal_seafloorcar = "metal",
        metalgrate = "metal",
        metalpanel = "panel",
        metalvehicle = "metal",
        slipperymetal = "metal",
        solidmetal = "metal",
        metalvent = "vent",
        plaster = "plaster",
        plastic = "plastic",
        plastic_barrel = "plastic",
        plastic_barrel_buoyant = "plastic",
        rubber = "rubber",
        sand = "sand",
        antlionsand = "sand",
        quicksand = "sand",
        snow = "sand",
        wood = "wood",
        wood_box = "wood",
        wood_crate = "wood",
        wood_furniture = "wood",
        wood_lowdensity = "wood",
        wood_panel = "wood",
        wood_plank = "wood",
        wood_solid = "wood"
    }

    local matToFolder = {
        [MAT_CONCRETE] = "concrete",
        [MAT_DIRT] = "earth",
        [MAT_GRATE] = "metal",
        [MAT_PLASTIC] = "plastic",
        [MAT_METAL] = "metal",
        [MAT_SAND] = "sand",
        [MAT_FOLIAGE] = "leaves",
        [MAT_TILE] = "marble",
        [MAT_VENT] = "vent",
        [MAT_WOOD] = "wood",
        [MAT_SNOW] = "sand",
        [MAT_SLOSH] = "sand"
    }

    local function findExistingFootstepRoot()
        for _, candidate in ipairs(FOOTSTEP_ROOT_CANDIDATES) do
            if file.IsDir("sound/" .. candidate, "GAME") then
                return candidate
            end
        end

        return FOOTSTEP_ROOT_CANDIDATES[1]
    end

    local function appendAll(target, source)
        for i = 1, #source do
            target[#target + 1] = source[i]
        end
    end

    local function classifySoundType(fileName)
        local lower = string.lower(fileName)

        if lower:find("jump", 1, true) then
            return "jump"
        end

        if lower:find("land", 1, true) then
            return "land"
        end

        return "step"
    end

    function PLUGIN:BuildMaterialSoundSets()
        local root = findExistingFootstepRoot()
        local _, folders = file.Find("sound/" .. root .. "/*", "GAME")

        self.materialSoundSets = {}

        for _, folder in ipairs(folders) do
            local set = {
                step = {},
                jump = {},
                land = {}
            }

            local wav = file.Find("sound/" .. root .. "/" .. folder .. "/*.wav", "GAME")
            local ogg = file.Find("sound/" .. root .. "/" .. folder .. "/*.ogg", "GAME")
            local mp3 = file.Find("sound/" .. root .. "/" .. folder .. "/*.mp3", "GAME")

            appendAll(wav, ogg)
            appendAll(wav, mp3)

            for _, fileName in ipairs(wav) do
                local soundPath = root .. "/" .. folder .. "/" .. fileName
                local soundType = classifySoundType(fileName)
                set[soundType][#set[soundType] + 1] = soundPath
            end

            -- If a folder lacks a category, fall back to steps.
            if #set.step == 0 then
                appendAll(set.step, set.jump)
                appendAll(set.step, set.land)
            end

            if #set.jump == 0 then
                appendAll(set.jump, set.step)
            end

            if #set.land == 0 then
                appendAll(set.land, set.step)
            end

            self.materialSoundSets[string.lower(folder)] = set
        end

        self.footstepRoot = root
    end

    function PLUGIN:GetMaterialFolderFromSurface(client)
        local prop, surfaceName, matType = client:GetSurfaceData()
        if not prop then
            return nil
        end

        surfaceName = string.lower(surfaceName or prop.name or "")
        local folder = surfaceToFolder[surfaceName]

        if folder then
            return folder
        end

        return matToFolder[matType]
    end

    function PLUGIN:GetMaterialSound(client, soundType)
        if not self.materialSoundSets then
            self:BuildMaterialSoundSets()
        end

        local folder = self:GetMaterialFolderFromSurface(client)
        if not folder then
            return nil
        end

        local set = self.materialSoundSets[string.lower(folder)]
        if not set then
            return nil
        end

        local pool = set[soundType] or set.step
        if not pool or #pool == 0 then
            return nil
        end

        return pool[math.random(#pool)]
    end

    function PLUGIN:EmitMaterialSound(client, soundType, volume)
        local soundPath = self:GetMaterialSound(client, soundType)
        if not soundPath then
            return false
        end

        IsEmittingPlayerStep = true
        EmitSound(soundPath, client:GetPos(), client:EntIndex(), CHAN_AUTO, volume)
        IsEmittingPlayerStep = nil

        return true
    end

    function PLUGIN:InitPostEntity()
        self:BuildMaterialSoundSets()
    end

    function PLUGIN:OnReloaded()
        self:BuildMaterialSoundSets()
    end

    function PLUGIN:Think()
        for _, client in pairs(player.GetAll()) do
            if not client.NextStepTime then
                client.NextStepTime = 0
                client.NextStepSide = false
                client.StepSkip = 0
                client.ixLastGrounded = client:IsFlagSet(FL_ONGROUND)
                client.ixNextJumpSound = 0
                client.ixNextLandSound = 0
                client.ixLastVelocityZ = client:GetVelocity().z
            end

            if client:IsDormant() or client.NextStepTime > CurTime() then
                client.ixLastGrounded = client:IsFlagSet(FL_ONGROUND)
                client.ixLastVelocityZ = client:GetVelocity().z
                continue
            end

            if client:GetMoveType() == MOVETYPE_NOCLIP then
                client.ixLastGrounded = false
                client.ixLastVelocityZ = 0
                continue
            end

            local onGround = client:IsFlagSet(FL_ONGROUND)
            local vel = client:GetVelocity()
            local velZ = vel.z

            if client.ixLastGrounded and not onGround and client:GetMoveType() != MOVETYPE_LADDER and client.ixNextJumpSound <= CurTime() then
                if vel.z > 100 then
                    self:EmitMaterialSound(client, "jump", 0.35)
                    client.ixNextJumpSound = CurTime() + 0.25
                end
            end

            if not client.ixLastGrounded and onGround and client:GetMoveType() != MOVETYPE_LADDER and client.ixNextLandSound <= CurTime() then
                local fallSpeed = math.max(0, -(client.ixLastVelocityZ or velZ))
                if fallSpeed >= 120 then
                    local volume = math.Clamp(math.Remap(fallSpeed, 120, 900, 0.25, 0.8), 0.25, 0.8)
                    self:EmitMaterialSound(client, "land", volume)
                    client.ixNextLandSound = CurTime() + 0.15
                end
            end

            client.ixLastGrounded = onGround
            client.ixLastVelocityZ = velZ

            if client:GetMoveType() != MOVETYPE_LADDER and not client:IsFlagSet(FL_ONGROUND) then
                continue
            end

            local char = client:GetCharacter()
            if not char then
                continue
            end

            if ix.config.Get("silentCrouching") and client:Crouching() then
                continue
            end

            if ix.config.Get("silentWalking") and client:KeyDown(IN_WALK) then
                continue
            end

            local horizontalVel = vel:Length()

            if horizontalVel < hook.Run("GetMinStepSpeed", client) then
                continue
            end

            local side = client.NextStepSide

            if hook.Run("HandlePlayerStep", client, side) == true then
                continue
            end

            client.NextStepTime = CurTime() + hook.Run("GetNextStepTime", client, horizontalVel)
            client.NextStepSide = not side
        end
    end

    function PLUGIN:OnPlayerHitGround(client, inWater, onFloater, speed)
        if not IsValid(client) or not client:IsPlayer() then
            return
        end

        if inWater or client:GetMoveType() == MOVETYPE_NOCLIP then
            return
        end

        if client.ixNextLandSound and client.ixNextLandSound > CurTime() then
            return
        end

        local volume = math.Clamp(math.Remap(speed, 200, 800, 0.3, 0.8), 0.25, 0.8)
        if self:EmitMaterialSound(client, "land", volume) then
            client.ixNextLandSound = CurTime() + 0.15
        end
    end

    function PLUGIN:HandlePlayerStep(client, side)
        -- Submerged footsteps play less often through a kinda weird method
        if client:WaterLevel() >= 1 then
            if client.StepSkip == 2 then
                client.StepSkip = 0
            else
                client.StepSkip = client.StepSkip + 1

                return true
            end
        end
    end

    -- GAMEMODE functions, act as fallbacks for hook.Run
    function GAMEMODE:GetMinStepSpeed(client)
        return ix.config.Get("walkSpeed") * client:GetCrouchedWalkSpeed()
    end

    function GAMEMODE:GetNextStepTime(client, vel)
        if client:GetMoveType() == MOVETYPE_LADDER then
            return 0.45
        end

        local val

        if client:WaterLevel() >= 1 then
            val = 0.6
        else
            if client:KeyDown(IN_WALK) and vel < 90 then
                val = 0.5 / (vel / 90)
            else
                val = math.max(math.Remap(vel, 90, 235, 0.5, 0.3), 0.2)
            end
        end

        if client:Crouching() then
            val = val + 0.2
        end

        return val
    end

    local ladderSurface = util.GetSurfaceData(util.GetSurfaceIndex("ladder"))
    local wadeSurface = util.GetSurfaceData(util.GetSurfaceIndex("wade"))

    function GAMEMODE:GetDefaultStepSound(client, side)
        if client:GetMoveType() == MOVETYPE_LADDER then
            return side and ladderSurface.stepRightSound or ladderSurface.stepLeftSound, 0.5
        elseif client:WaterLevel() >= 1 then
            return side and wadeSurface.stepRightSound or wadeSurface.stepLeftSound, client:IsRunning() and 0.65 or 0.25
        else
            local volume = client:IsRunning() and 0.5 or 0.2
            local plugin = ix.plugin and ix.plugin.Get and ix.plugin.Get("footsteps")
            local custom = plugin and plugin.GetMaterialSound and plugin:GetMaterialSound(client, "step")

            if custom then
                return custom, volume
            end

            local snd

            local prop = client:GetSurfaceData()

            if prop then
                snd = side and prop.stepRightSound or prop.stepLeftSound
            else
                snd = side and "Default.StepRight" or "Default.StepLeft"
            end

            return snd, volume
        end
    end

    function GAMEMODE:ModifyPlayerStep(client, data)
        local character = client:GetCharacter()

        if character then
            local class = ix.class.Get(character:GetClass())
            if class and class.ModifyPlayerStep then
                class:ModifyPlayerStep(client, data)
            end

            local faction = ix.faction.Get(character:GetFaction())
            if faction and faction.ModifyPlayerStep then
                faction:ModifyPlayerStep(client, data)
            end
        end

        if client:Crouching() then
            data.volume = data.volume * 0.65
        end
    end

    function GAMEMODE:HandlePlayerStep(client, side)
        local char = client:GetCharacter()
        if not char then return end
        
        local snd, volume = hook.Run("GetDefaultStepSound", client, side)

        local data = {
            snd = snd,
            side = side,
            volume = volume,
            ladder = client:GetMoveType() == MOVETYPE_LADDER,
            submerged = client:WaterLevel() >= 1,
            running = client:IsRunning()
        }

        if hook.Run("ModifyPlayerStep", client, data) == false then
            return
        end

        volume = data.volume * ix.config.Get("footstepVolumeMultiplier")

        local stealth = char:GetAttribute("stealth", 0) or 0
        if stealth > 0 then
            volume = volume * ( 1 - stealth / ix.config.Get("maxAttributes") )
        end

        if ix.config.Get("allowPersonalFootstepVolume") then
            volume = volume * ix.option.Get("footstepVolume")
        end

        IsEmittingPlayerStep = true
        EmitSound(data.snd, client:GetPos(), client:EntIndex(), CHAN_AUTO, volume)
        IsEmittingPlayerStep = nil
    end
end

local playerMeta = FindMetaTable("Player")
local offset = Vector(0, 0, 16)

function playerMeta:GetSurfaceData()
    local mins, maxs = self:GetHull()
    local tr = util.TraceHull({
        start = self:GetPos(),
        endpos = self:GetPos() - offset,
        filter = {self},
        mins = mins,
        maxs = maxs,
        collisiongroup = COLLISION_GROUP_PLAYER_MOVEMENT
    })

    local data = util.GetSurfaceData(tr.SurfaceProps)
    if not data then
        return nil
    end

    return data, util.GetSurfacePropName(tr.SurfaceProps), tr.MatType
end
