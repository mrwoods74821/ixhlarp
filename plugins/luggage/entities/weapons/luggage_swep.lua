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

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
end

function SWEP:PlaySequence(name, fallbackAct)
	local seq = self:LookupSequence(name)
	if (seq >= 0) then
		self:ResetSequence(seq)
		self:SetPlaybackRate(1)
		return self:SequenceDuration()
	elseif (fallbackAct) then
		return self:SendWeaponAnim(fallbackAct)
	end
	return 0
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
	self.NextIdle = nil
	self.NextIdle = CurTime() + self:PlaySequence("lol_draw", ACT_VM_DRAW)
	return true
end

function SWEP:Think()
	if (self.NextIdle and CurTime() >= self.NextIdle) then
		self.NextIdle = nil
		self:PlaySequence("lol_idle", ACT_VM_IDLE)
	end

	-- Loop idle if it finishes (for non-looping sequences)
	local idleSeq = self:LookupSequence("lol_idle")
	if (idleSeq >= 0 and self:GetSequence() == idleSeq and self:GetCycle() >= 0.99) then
		self:PlaySequence("lol_idle", ACT_VM_IDLE)
	end
end

function SWEP:Holster()
	self:PlaySequence("lol_hlst", ACT_VM_HOLSTER)
	return true
end

function SWEP:DrawWorldModel()
	return
end
