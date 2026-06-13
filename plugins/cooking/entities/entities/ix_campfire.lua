ENT.Type = "anim"
ENT.PrintName = "Campfire"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

function ENT:Initialize()
	if (SERVER) then
		self:SetModel("models/willardnetworks/skills/campfire.mdl")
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
		self:SetNetVar("temperature", 20)
		self:SetNetVar("grillInstalled", false)

		local slots = {}
		for i = 1, 2 do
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
	end
end

if (SERVER) then
	local PLUGIN = ix.plugin.Get("cooking")

	function ENT:SpawnFunction(client, trace)
		local angles = (trace.HitPos - client:GetPos()):Angle()
		angles.r = 0
		angles.p = 0
		angles.y = angles.y + 180

		local entity = ents.Create("ix_campfire")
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

		net.Start("ixCookingCampfireOpen")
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
		name:SetText("Campfire")
		name:SizeToContents()

		local active = self:GetNetVar("active", false)
		local fuel = self:GetNetVar("fuel", 0)

		local status = container:AddRow("status")
		status:SetText(string.format("Status: %s", active and "LIT" or "UNLIT"))
		status:SetTextColor(active and Color(255, 150, 50) or Color(150, 150, 150))
		status:SizeToContents()

		local fuelRow = container:AddRow("fuel")
		fuelRow:SetText(string.format("Wood Fuel: %d%%", fuel))
		fuelRow:SetTextColor(fuel > 20 and Color(200, 200, 200) or Color(220, 100, 50))
		fuelRow:SizeToContents()

		local useTip = container:AddRow("useTip")
		local useKey = input.LookupBinding("+use") or "E"
		useTip:SetText(string.format("Press [%s] to manage the campfire.", useKey:upper()))
		useTip:SizeToContents()
	end

	function ENT:Think()
		if (self:GetNetVar("active", false)) then
			local dlight = DynamicLight(self:EntIndex())
			if (dlight) then
				dlight.pos = self:GetPos() + self:GetUp() * 12
				dlight.r = 255
				dlight.g = 120
				dlight.b = 30
				dlight.brightness = 1.2
				dlight.Decay = 1000
				dlight.Size = 192
				dlight.DieTime = CurTime() + 0.1
			end

			-- Emit smoke on client side!
			if (math.random(1, 4) == 1) then
				local emitter = ParticleEmitter(self:GetPos())
				if (emitter) then
					local smoke = emitter:Add("particles/smokey", self:GetPos() + self:GetUp() * 8 + VectorRand() * 4)
					if (smoke) then
						smoke:SetVelocity(Vector(0, 0, math.random(20, 40)) + VectorRand() * 5)
						smoke:SetDieTime(math.Rand(1.5, 3))
						smoke:SetStartAlpha(math.random(50, 120))
						smoke:SetEndAlpha(0)
						smoke:SetStartSize(math.random(10, 15))
						smoke:SetEndSize(math.random(25, 45))
						smoke:SetRoll(math.Rand(-180, 180))
						smoke:SetRollDelta(math.Rand(-0.2, 0.2))
						smoke:SetColor(50, 50, 50)
					end
					emitter:Finish()
				end
			end
		end
	end
end
