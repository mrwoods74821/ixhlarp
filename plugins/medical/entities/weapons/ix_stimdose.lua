AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.PrintName = "Stimdose"
SWEP.Author = "dayflare"
SWEP.Category = "Medical"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/synapse/vm/c_syn_hlastimdose.mdl"
SWEP.WorldModel = "models/hls/alyxports/hla_stimdose.mdl"
SWEP.UseHands = false
SWEP.ViewModelFOV = 54
SWEP.Slot = 5
SWEP.SlotPos = 2

SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 2.5
SWEP.Primary.HealAmount = 20
SWEP.Primary.Range = 64
SWEP.Primary.Sounds = {
    "combine_tech/healthpen/syringe_inject1.mp3",
    "combine_tech/healthpen/syringe_inject2.mp3"
}

SWEP.HoldType = "passive"
SWEP.IsAlwaysRaised = true

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

function SWEP:Deploy()
    local owner = self:GetOwner()
    if (IsValid(owner)) then
        owner:SetNW2Float("itemAnimEnd", CurTime() + 0.5)
    end
    self:SendWeaponAnim(ACT_VM_DRAW)
    return true
end

function SWEP:Think()
    local owner = self:GetOwner()
    if (!IsValid(owner)) then return end
    
    -- Keep the sponge animation active while the weapon is equipped
    owner:SetNW2Float("itemAnimEnd", CurTime() + 0.5)
end

function SWEP:Holster()
    local owner = self:GetOwner()
    if (IsValid(owner)) then
        owner:SetNW2Float("itemAnimEnd", 0)
    end
    return true
end

function SWEP:PrimaryAttack()
    if (self:GetNextPrimaryFire() > CurTime()) then return end
    
    local owner = self:GetOwner()
    if (!IsValid(owner)) then return end
    
    -- Trace for target player
    local tr = util.TraceLine({
        start = owner:GetShootPos(),
        endpos = owner:GetShootPos() + owner:GetAimVector() * self.Primary.Range,
        filter = owner,
        mask = MASK_SHOT_HULL
    })
    
    local target = tr.Entity
    local isTargetPlayer = IsValid(target) and target:IsPlayer()
    
    -- Play animation based on target
    if (isTargetPlayer) then
        self:SendWeaponAnim(ACT_VM_SECONDARYATTACK)
    else
        self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    end
    
    -- Store target for timer
    local healTarget = isTargetPlayer and target or owner
    
    -- Timer for healing after animation
    timer.Simple(0.8, function()
        if (!IsValid(self) or !IsValid(owner)) then return end
        
        if (IsValid(healTarget)) then
            local health = healTarget:Health()
            local maxHealth = healTarget:GetMaxHealth()
            healTarget:SetHealth(math.min(maxHealth, health + self.Primary.HealAmount))
        end
        
        -- Sound
        local sound = self.Primary.Sounds[math.random(1, #self.Primary.Sounds)]
        owner:EmitSound(sound, 60, 100)
        
        -- Consume item
        self:ConsumeItem()
    end)
    
    self:SetNextPrimaryFire(CurTime() + self.Primary.Delay)
    
    -- Remove weapon after use
    timer.Simple(1.5, function()
        if (IsValid(self) and IsValid(owner)) then
            if (SERVER) then
                owner:StripWeapon(self:GetClass())
            end
        end
    end)
end

function SWEP:ConsumeItem()
    if (CLIENT) then return end
    
    local owner = self:GetOwner()
    if (!IsValid(owner)) then return end
    
    local char = owner:GetCharacter()
    if (!char) then return end
    
    local inv = char:GetInventory()
    if (!inv) then return end
    
    local items = inv:GetItems()
    local consumed = false
    
    -- Find the equipped item matching this SWEP class
    for _, item in pairs(items) do
        if (item.isMedical and item.class == self:GetClass() and item:GetData("equipped", false)) then
            item:SetData("equipped", false)
            item:Remove()
            consumed = true
            break
        end
    end
    
    -- Fallback: find any item of this class
    if (!consumed) then
        for _, item in pairs(items) do
            if (item.class == self:GetClass()) then
                item:SetData("equipped", false)
                item:Remove()
                consumed = true
                break
            end
        end
    end
end

function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    if (!IsValid(owner)) then
        self:DrawModel()
        return
    end
    
    local bone = nil
    local boneNames = {
        "ValveBiped.Bip01_R_Hand",
        "Bip01_R_Hand",
        "ValveBiped.Bip01_R_Hand",
        "hand_r",
        "Hand_R"
    }
    
    for _, boneName in ipairs(boneNames) do
        bone = owner:LookupBone(boneName)
        if (bone and bone > 0) then
            break
        end
    end
    
    if (!bone) then
        self:DrawModel()
        return
    end
    
    local pos, ang = owner:GetBonePosition(bone)
    if (!pos or !ang) then
        local matrix = owner:GetBoneMatrix(bone)
        if (matrix) then
            pos = matrix:GetTranslation()
            ang = matrix:GetAngles()
        end
    end
    
    if (!pos or !ang) then
        self:DrawModel()
        return
    end
    
    pos = pos + ang:Forward() * 3 + ang:Right() * 0.5 + ang:Up() * 0.5
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 180)
    
    self:SetRenderOrigin(pos)
    self:SetRenderAngles(ang)
    self:DrawModel()
    self:SetRenderOrigin(nil)
    self:SetRenderAngles(nil)
end
