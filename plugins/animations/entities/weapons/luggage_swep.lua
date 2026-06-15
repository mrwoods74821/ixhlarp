AddCSLuaFile()

SWEP.Base = "weapon_base"
SWEP.PrintName = "Luggage"
SWEP.Author = "Dayflare"
SWEP.Category = "Other"
SWEP.Spawnable = false
SWEP.AdminSpawnable = false

SWEP.ViewModel = Model("models/weapons/v_suitcase_passenger.mdl")
SWEP.WorldModel = Model("models/props_c17/SuitCase_Passenger_Physics.mdl")
SWEP.UseHands = false
SWEP.Slot = 0
SWEP.SlotPos = 99

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.HoldType = "normal"
SWEP.IsAlwaysLowered = true
SWEP.LowerAngles = Angle(0, 0, 0)

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PrimaryAttack()
	return false
end

function SWEP:SecondaryAttack()
	return false
end

function SWEP:Reload()
	return false
end

function SWEP:Deploy()
	return true
end

function SWEP:Holster()
	return true
end

function SWEP:DrawWorldModel()
	return
end
