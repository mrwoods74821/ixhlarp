ENT.Type = "anim"
ENT.PrintName = "Dirty Oven"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

function ENT:Initialize()
	if (SERVER) then
		self:SetModel("models/hls/hawke/stove_01_body.mdl")
		self:SetSkin(1)
		self:SetUseType(SIMPLE_USE)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:DrawShadow(true)

		local phys = self:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:EnableMotion(false)
		end

		local slots = {}
		for i = 1, 8 do
			slots[i] = {
				recipeID = nil,
				progress = 0,
				perfection = 100,
				tool = nil,
				actionType = nil,
				actionTime = nil,
				actionCount = 0,
				actionTotal = 0,
				hasOil = false
			}
		end
		self:SetNetVar("slots", slots)
		self:SetNetVar("burnerTemps", {20, 20, 20, 20})
		self:SetNetVar("burnerTargets", {20, 20, 20, 20})
		self:SetNetVar("burnerSettings", {0, 0, 0, 0})
		self:SetNetVar("ovenTemp", 20)
		self:SetNetVar("ovenTarget", 20)
		self:SetNetVar("active", false)
	end
end

if (SERVER) then
	local PLUGIN = ix.plugin.Get("cooking")

	function ENT:SpawnFunction(client, trace)
		local angles = (trace.HitPos - client:GetPos()):Angle()
		angles.r = 0
		angles.p = 0
		angles.y = angles.y + 180

		local entity = ents.Create("ix_stove")
		entity:SetPos(trace.HitPos)
		entity:SetAngles(angles)
		entity:Spawn()

		if (PLUGIN and PLUGIN.SaveData) then
			PLUGIN:SaveData()
		end

		return entity
	end

	function ENT:Use(activator)
		if (!IsValid(activator) or !activator:IsPlayer() or !activator:Alive()) then
			return
		end

		local character = activator:GetCharacter()
		if (!character) then
			return
		end

		net.Start("ixCookingStoveOpen")
			net.WriteEntity(self)
		net.Send(activator)
	end

	function ENT:OnRemove()
		local PLUGIN = ix.plugin.Get("cooking")
		if (PLUGIN) then
			timer.Simple(0, function()
				if (PLUGIN.SaveData) then
					PLUGIN:SaveData()
				end
			end)
		end
	end
else

	function ENT:Think()
		if (self:GetNetVar("active", false)) then
			local dlight = DynamicLight(self:EntIndex())
			if (dlight) then
				dlight.pos = self:GetPos() + self:GetUp() * 32
				dlight.r = 255
				dlight.g = 120
				dlight.b = 30 -- Orange propane flame light
				dlight.brightness = 0.8
				dlight.Decay = 1000
				dlight.Size = 96
				dlight.DieTime = CurTime() + 0.1
			end
		end
	end
end
