ENT.Type = "anim"
ENT.PrintName = "Gas Stove"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

function ENT:Initialize()
	if (SERVER) then
		self:SetModel("models/hls/hawke/stove_01_body.mdl")
		self:SetUseType(SIMPLE_USE)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:DrawShadow(true)

		local phys = self:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:EnableMotion(false)
		end

		self:SetNetVar("active", false)
		self:SetNetVar("fuel", 0)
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
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(container)
		local name = container:AddRow("name")
		name:SetImportant()
		name:SetText("Gas Stove")
		name:SizeToContents()

		local active = self:GetNetVar("active", false)
		local propaneItem = self:GetNetVar("propaneItem")

		local status = container:AddRow("status")
		status:SetText(string.format("Status: %s", active and "ACTIVE" or "OFF"))
		status:SetTextColor(active and Color(100, 220, 100) or Color(220, 100, 100))
		status:SizeToContents()

		local fuelRow = container:AddRow("fuel")
		if (propaneItem) then
			fuelRow:SetText(string.format("Propane Gas Level: %d%%", propaneItem.fuel or 0))
			fuelRow:SetTextColor((propaneItem.fuel or 0) > 20 and Color(200, 200, 200) or Color(220, 100, 100))
		else
			fuelRow:SetText("Propane Canister: NOT INSTALLED")
			fuelRow:SetTextColor(Color(220, 100, 100))
		end
		fuelRow:SizeToContents()

		local useTip = container:AddRow("useTip")
		local useKey = input.LookupBinding("+use") or "E"
		useTip:SetText(string.format("Press [%s] to open stove controls.", useKey:upper()))
		useTip:SizeToContents()
	end

	function ENT:Think()
		if (self:GetNetVar("active", false)) then
			local dlight = DynamicLight(self:EntIndex())
			if (dlight) then
				dlight.pos = self:GetPos() + self:GetUp() * 32
				dlight.r = 100
				dlight.g = 150
				dlight.b = 255 -- Blue propane flame light
				dlight.brightness = 0.8
				dlight.Decay = 1000
				dlight.Size = 96
				dlight.DieTime = CurTime() + 0.1
			end
		end
	end
end
