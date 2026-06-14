local PLUGIN = PLUGIN

local IsEmittingPlayerStep = false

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
        "borealalyph/footsteps/player",
        "borealalyph/player/step"
    }

    local COMBINE_ROOT = "borealalyph/footsteps/combine_soldier"
    local COMBINE_FOLDER_MAP = {
        concrete = "pave",
        dirt = "dirt",
        intwood = "wood",
        metal = "metal",
        water = "water"
    }

    local surfaceToFolder = {
        cardboard = "wood",
        carpet = "grass",
        cloth = "grass",
        concrete = "pave",
        concrete_block = "pave",
        dirt = "dirt",
        mud = "dirt",
        earth = "dirt",
        gravel = "gravel",
        rock = "gravel",
        dirtrock = "gravel",
        baserock = "gravel",
        foliage = "grass",
        leaves = "grass",
        grass = "grass",
        tile = "tile",
        ceiling_tile = "tile",
        porcelain = "tile",
        pottery = "tile",
        glass = "tile",
        chainlink = "metal",
        combine_metal = "metal",
        metal = "metal",
        metal_barrel = "metal",
        metal_bouncy = "metal",
        metal_seafloorcar = "metal",
        metalgrate = "metal",
        metalpanel = "metal",
        metalvehicle = "metal",
        slipperymetal = "metal",
        solidmetal = "metal",
        metalvent = "metal",
        plaster = "pave",
        plastic = "pave",
        plastic_barrel = "wood",
        plastic_barrel_buoyant = "wood",
        rubber = "pave",
        sand = "dirt",
        antlionsand = "dirt",
        quicksand = "dirt",
        sandbarrel = "dirt",
        snow = "snow",
        snowice = "snow",
        ice = "snow",
        slosh = "dirt",
        puddle = "dirt",
        slime = "dirt",
        wood = "wood",
        wood_box = "wood",
        wood_crate = "wood",
        wood_furniture = "wood",
        wood_lowdensity = "wood",
        wood_panel = "wood",
        wood_plank = "wood",
        wood_solid = "wood",
        paper = "grass",
        flesh = "grass",
        zombieflesh = "grass",
        alienflesh = "grass",
        bloodyflesh = "grass",
        armorflesh = "metal",
        watermelon = "grass",
        pavement = "pave",
        asphalt = "pave",
        brick = "pave"
    }

    local matToFolder = {}

    local function setMat(mat, folder)
        if mat ~= nil then
            matToFolder[mat] = folder
        end
    end

    setMat(MAT_CONCRETE, "pave")
    setMat(MAT_DIRT, "dirt")
    setMat(MAT_GRATE, "metal")
    setMat(MAT_PLASTIC, "pave")
    setMat(MAT_METAL, "metal")
    setMat(MAT_SAND, "dirt")
    setMat(MAT_FOLIAGE, "grass")
    setMat(MAT_TILE, "tile")
    setMat(MAT_VENT, "metal")
    setMat(MAT_WOOD, "wood")
    setMat(MAT_SNOW, "snow")
    setMat(MAT_SLOSH, "dirt")
    setMat(MAT_GLASS, "tile")
    setMat(MAT_GRASS, "grass")
    setMat(MAT_ICE, "snow")
    setMat(MAT_ROCK, "gravel")
    setMat(MAT_FLESH, "grass")
    setMat(MAT_BLOODYFLESH, "grass")
    setMat(MAT_ALIENFLESH, "grass")
    setMat(MAT_ZOMBIEFLESH, "grass")
    setMat(MAT_COMPUTER, "metal")

    local function appendAll(target, source)
        for i = 1, #source do
            target[#target + 1] = source[i]
        end
    end

    local function classifySoundType(fileName)
        local lower = string.lower(fileName)

        if lower:find("land", 1, true) then
            return "land"
        end

        if lower:find("jump", 1, true) then
            return "jump"
        end

        if lower:find("run_left", 1, true) then
            return "run_left"
        end

        if lower:find("run_right", 1, true) then
            return "run_right"
        end

        if lower:find("walk_left", 1, true) then
            return "walk_left"
        end

        if lower:find("walk_right", 1, true) then
            return "walk_right"
        end

        return "step"
    end

    -- Foley sounds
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

    local function playFoley(client, running)
        local char = client:GetCharacter()
        if not char then return end

        local faction = char:GetFaction()
        local foleyType
        local volume = 0.15

        if faction == FACTION_CITIZEN or faction == FACTION_SECURITYCOUNCIL then
            foleyType = "cloth"
        elseif faction == FACTION_CPF or faction == FACTION_IRT then
            foleyType = "parka"
            if running then
                local gear = foleySounds.gear_rattle
                if gear and #gear > 0 then
                    local snd = gear[math.random(#gear)]
                    EmitSound(snd, client:GetPos(), client:EntIndex(), CHAN_AUTO, volume * 0.6)
                end
            end
        elseif faction == FACTION_VORTIGAUNT then
            return
        end

        if foleyType then
            local pool = foleySounds[foleyType]
            if pool and #pool > 0 then
                local snd = pool[math.random(#pool)]
                EmitSound(snd, client:GetPos(), client:EntIndex(), CHAN_AUTO, volume)
            end
        end
    end

    function PLUGIN:BuildMaterialSoundSets()
        self.materialSoundSets = {}

        for _, root in ipairs(FOOTSTEP_ROOT_CANDIDATES) do
            if not file.IsDir("sound/" .. root, "GAME") then
                continue
            end

            self:ScanFootstepRoot(root, "")
        end

        -- Merge woodcreaky into wood for extra variety (creaky sounds + jump sounds)
        if self.materialSoundSets["woodcreaky"] and self.materialSoundSets["wood"] then
            local wood = self.materialSoundSets["wood"]
            local creaky = self.materialSoundSets["woodcreaky"]
            for _, soundType in ipairs({"step", "jump", "land", "run_left", "run_right", "walk_left", "walk_right"}) do
                appendAll(wood[soundType], creaky[soundType])
            end
            self.materialSoundSets["woodcreaky"] = nil
        end

        for _, set in pairs(self.materialSoundSets) do
            if #set.run_left == 0 then
                appendAll(set.run_left, set.walk_left)
            end
            if #set.run_right == 0 then
                appendAll(set.run_right, set.walk_right)
            end
            if #set.walk_left == 0 then
                appendAll(set.walk_left, set.run_left)
            end
            if #set.walk_right == 0 then
                appendAll(set.walk_right, set.run_right)
            end
            if #set.step == 0 then
                appendAll(set.step, set.walk_left)
                appendAll(set.step, set.walk_right)
                appendAll(set.step, set.run_left)
                appendAll(set.step, set.run_right)
            end
            if #set.jump == 0 then
                appendAll(set.jump, set.land)
                appendAll(set.jump, set.step)
            end
            if #set.land == 0 then
                appendAll(set.land, set.step)
            end
        end

        self.footstepRoot = FOOTSTEP_ROOT_CANDIDATES[1]
        self:BuildCombineMaterialSoundSets()
    end

    function PLUGIN:BuildCombineMaterialSoundSets()
        self.combineMaterialSoundSets = {}

        if not file.IsDir("sound/" .. COMBINE_ROOT, "GAME") then
            return
        end

        local _, folders = file.Find("sound/" .. COMBINE_ROOT .. "/*", "GAME")

        for _, folder in ipairs(folders) do
            local targetFolder = COMBINE_FOLDER_MAP[string.lower(folder)]
            if not targetFolder then continue end

            local set = {
                step = {},
                jump = {},
                land = {},
                run_left = {},
                run_right = {},
                walk_left = {},
                walk_right = {}
            }

            local wav = file.Find("sound/" .. COMBINE_ROOT .. "/" .. folder .. "/*.wav", "GAME")
            local ogg = file.Find("sound/" .. COMBINE_ROOT .. "/" .. folder .. "/*.ogg", "GAME")
            local mp3 = file.Find("sound/" .. COMBINE_ROOT .. "/" .. folder .. "/*.mp3", "GAME")

            appendAll(wav, ogg)
            appendAll(wav, mp3)

            for _, fileName in ipairs(wav) do
                local soundPath = COMBINE_ROOT .. "/" .. folder .. "/" .. fileName
                local soundType = classifySoundType(fileName)
                set[soundType][#set[soundType] + 1] = soundPath
            end

            if #set.run_left == 0 then
                appendAll(set.run_left, set.walk_left)
            end
            if #set.run_right == 0 then
                appendAll(set.run_right, set.walk_right)
            end
            if #set.walk_left == 0 then
                appendAll(set.walk_left, set.run_left)
            end
            if #set.walk_right == 0 then
                appendAll(set.walk_right, set.run_right)
            end
            if #set.step == 0 then
                appendAll(set.step, set.walk_left)
                appendAll(set.step, set.walk_right)
                appendAll(set.step, set.run_left)
                appendAll(set.step, set.run_right)
            end
            if #set.jump == 0 then
                appendAll(set.jump, set.land)
                appendAll(set.jump, set.step)
            end
            if #set.land == 0 then
                appendAll(set.land, set.step)
            end

            if not self.combineMaterialSoundSets[targetFolder] then
                self.combineMaterialSoundSets[targetFolder] = set
            else
                for _, soundType in ipairs({"step", "jump", "land", "run_left", "run_right", "walk_left", "walk_right"}) do
                    appendAll(self.combineMaterialSoundSets[targetFolder][soundType], set[soundType])
                end
            end
        end
    end

    function PLUGIN:ScanFootstepRoot(root, relativePath)
        local fullPath = relativePath ~= "" and root .. "/" .. relativePath or root
        local _, folders = file.Find("sound/" .. fullPath .. "/*", "GAME")
        local wav = file.Find("sound/" .. fullPath .. "/*.wav", "GAME")
        local ogg = file.Find("sound/" .. fullPath .. "/*.ogg", "GAME")
        local mp3 = file.Find("sound/" .. fullPath .. "/*.mp3", "GAME")

        appendAll(wav, ogg)
        appendAll(wav, mp3)

        local targetFolder
        if relativePath == "" then
            targetFolder = nil
        else
            local firstSlash = relativePath:find("/")
            if firstSlash then
                targetFolder = string.lower(relativePath:sub(1, firstSlash - 1))
            else
                targetFolder = string.lower(relativePath)
            end
        end

        if targetFolder and #wav > 0 then
            if not self.materialSoundSets[targetFolder] then
                self.materialSoundSets[targetFolder] = {
                    step = {},
                    jump = {},
                    land = {},
                    run_left = {},
                    run_right = {},
                    walk_left = {},
                    walk_right = {}
                }
            end

            local set = self.materialSoundSets[targetFolder]
            for _, fileName in ipairs(wav) do
                local soundPath = fullPath .. "/" .. fileName
                local soundType = classifySoundType(fileName)
                set[soundType][#set[soundType] + 1] = soundPath
            end
        end

        for _, folder in ipairs(folders) do
            local nextPath = relativePath ~= "" and relativePath .. "/" .. folder or folder
            self:ScanFootstepRoot(root, nextPath)
        end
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

    function PLUGIN:GetMaterialSound(client, soundType, running, side)
        if not self.materialSoundSets then
            self:BuildMaterialSoundSets()
        end

        local folder = self:GetMaterialFolderFromSurface(client)
        if not folder then
            return nil
        end

        folder = string.lower(folder)
        local set = self.materialSoundSets[folder]

        -- Faction-specific combine soldier sounds for CPF and IRT
        if self.combineMaterialSoundSets then
            local char = client:GetCharacter()
            if char then
                local faction = char:GetFaction()
                if faction == FACTION_CPF or faction == FACTION_IRT then
                    local combineSet = self.combineMaterialSoundSets[folder]
                    if combineSet and (#combineSet.step > 0 or #combineSet.run_left > 0 or #combineSet.walk_left > 0) then
                        set = combineSet
                    end
                end
            end
        end

        if not set then
            return nil
        end

        local pool
        if soundType == "step" then
            if running then
                pool = side and set.run_right or set.run_left
                if not pool or #pool == 0 then
                    pool = side and set.walk_right or set.walk_left
                end
            else
                pool = side and set.walk_right or set.walk_left
                if not pool or #pool == 0 then
                    pool = side and set.run_right or set.run_left
                end
            end

            if not pool or #pool == 0 then
                pool = set.step
            end
        else
            pool = set[soundType] or set.step
        end

        if not pool or #pool == 0 then
            return nil
        end

        return pool[math.random(#pool)]
    end

    function PLUGIN:EmitMaterialSound(client, soundType, volume, running, side)
        local soundPath = self:GetMaterialSound(client, soundType, running, side)
        if not soundPath then
            return false
        end

        IsEmittingPlayerStep = true
        EmitSound(soundPath, client:GetPos(), client:EntIndex(), CHAN_AUTO, volume)
        IsEmittingPlayerStep = false

        return true
    end

    function PLUGIN:InitPostEntity()
        self:BuildMaterialSoundSets()
        buildFoleySounds()
    end

    function PLUGIN:OnReloaded()
        self:BuildMaterialSoundSets()
        buildFoleySounds()
    end

    function PLUGIN:Think()
        for _, client in ipairs(player.GetAll()) do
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
            local custom = plugin and plugin.GetMaterialSound and plugin:GetMaterialSound(client, "step", client:IsRunning(), side)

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
        IsEmittingPlayerStep = false

        playFoley(client, client:IsRunning())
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
