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
    self:SendWeaponAnim(ACT_VM_DRAW)
    
    local owner = self:GetOwner()
    if (IsValid(owner) and owner:LookupSequence("idle_all_sponge") != -1) then
        owner:SetSequence("idle_all_sponge")
    end
    
    return true
end

function SWEP:Holster()
    return true
end

function SWEP:Think()
    local owner = self:GetOwner()
    if (!IsValid(owner)) then return end
    
    if (self:GetNextPrimaryFire() > CurTime()) then return end
    
    local vel = owner:GetVelocity():Length()
    local isCrouching = owner:Crouching()
    local seq
    
    if (isCrouching) then
        if (vel > 10) then
            seq = "crouch_walk_sponge"
        else
            seq = "crouchidlehide_sponge"
        end
    elseif (vel > 250) then
        seq = "run_all_sponge"
    elseif (vel > 10) then
        seq = "walk_all_sponge"
    else
        seq = "idle_all_sponge"
    end
    
    if (owner:LookupSequence(seq) != -1 and owner:GetSequenceName(owner:GetSequence()) != seq) then
        owner:SetSequence(seq)
    end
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
    
    local bone = owner:LookupBone("ValveBiped.Bip01_R_Hand")
    if (!bone) then
        self:DrawModel()
        return
    end
    
    local pos, ang = owner:GetBonePosition(bone)
    
    pos = pos + ang:Forward() * 2 + ang:Right() * -3 + ang:Up() * -2
    ang:RotateAroundAxis(ang:Up(), 180)
    ang:RotateAroundAxis(ang:Forward(), 90)
    
    local oldPos = self:GetPos()
    local oldAng = self:GetAngles()
    
    self:SetPos(pos)
    self:SetAngles(ang)
    self:DrawModel()
    self:SetPos(oldPos)
    self:SetAngles(oldAng)
end
