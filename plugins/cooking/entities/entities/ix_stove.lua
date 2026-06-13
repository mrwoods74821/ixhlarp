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
	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(container)
		local name = container:AddRow("name")
		name:SetImportant()
		name:SetText("Dirty Oven")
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
		useTip:SetText(string.format("Press [%s] to open dirty oven controls.", useKey:upper()))
		useTip:SizeToContents()
	end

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
