AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.PrintName = "Bandage"
SWEP.Author = "dayflare"
SWEP.Category = "Medical"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/synapse/vm/c_synapse_medicalrag.mdl"
SWEP.WorldModel = "models/synapse/props/medical_rag.mdl"
SWEP.UseHands = false
SWEP.ViewModelFOV = 54
SWEP.Slot = 5
SWEP.SlotPos = 1

SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 2.0
SWEP.Primary.HealAmount = 15
SWEP.Primary.Sound = "foley/inventory/inv_bandage.wav"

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
    
    -- Play animation
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    
    -- Timer for healing after animation
    timer.Simple(0.8, function()
        if (!IsValid(self) or !IsValid(owner)) then return end
        
        -- Heal
        local health = owner:Health()
        local maxHealth = owner:GetMaxHealth()
        owner:SetHealth(math.min(maxHealth, health + self.Primary.HealAmount))
        
        -- Stop bleeding if buffs plugin exists
        if (ix and ix.plugin and ix.plugin.Get) then
            local buffsPlugin = ix.plugin.Get("buffs")
            if (buffsPlugin and buffsPlugin.RemoveBuff) then
                buffsPlugin:RemoveBuff(owner, "bleeding")
            end
        end
        
        -- Sound
        owner:EmitSound(self.Primary.Sound, 60, 100)
        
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
