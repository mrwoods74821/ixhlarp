AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.PrintName = "Medical Kit"
SWEP.Author = "dayflare"
SWEP.Category = "Medical"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = "models/synapse/vm/c_synapse_healthkit.mdl"
SWEP.WorldModel = "models/synapse/props/healthkit.mdl"
SWEP.UseHands = false
SWEP.ViewModelFOV = 54
SWEP.Slot = 5
SWEP.SlotPos = 4

SWEP.Primary.Automatic = false
SWEP.Primary.Delay = 2.5
SWEP.Primary.HealAmount = 45
SWEP.Primary.Sound = "items/smallmedkit1.wav"

SWEP.HoldType = "normal"
SWEP.IsAlwaysRaised = true

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

function SWEP:Deploy()
    self:SendWeaponAnim(ACT_VM_DRAW)
    return true
end

function SWEP:Holster()
    return true
end

function SWEP:PrimaryAttack()
    if (self:GetNextPrimaryFire() > CurTime()) then return end
    
    local owner = self:GetOwner()
    if (!IsValid(owner)) then return end
    
    -- Play animation
    self:SendWeaponAnim(ACT_VM_PRIMARYATTACK)
    owner:SetAnimation(PLAYER_ATTACK1)
    
    -- Timer for healing after animation
    timer.Simple(0.8, function()
        if (!IsValid(self) or !IsValid(owner)) then return end
        
        -- Heal
        local health = owner:Health()
        local maxHealth = owner:GetMaxHealth()
        owner:SetHealth(math.min(maxHealth, health + self.Primary.HealAmount))
        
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
