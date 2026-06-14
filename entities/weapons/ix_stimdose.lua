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
