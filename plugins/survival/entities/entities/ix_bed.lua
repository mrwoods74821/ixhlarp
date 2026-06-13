ENT.Type = "anim"
ENT.PrintName = "Bed"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true

function ENT:Initialize()
	if (SERVER) then
		if (self:GetModel() == "" or self:GetModel() == "models/error.mdl") then
			self:SetModel("models/props/gg_vietnam/dirty_mattress03.mdl")
		end
		self:SetUseType(SIMPLE_USE)
		self:PhysicsInit(SOLID_VPHYSICS)
		self:SetSolid(SOLID_VPHYSICS)
		self:DrawShadow(true)

		local phys = self:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:EnableMotion(false)
		end
	end
end

if (SERVER) then
	local PLUGIN = ix.plugin.Get("survival")

	function ENT:SpawnFunction(client, trace)
		local angles = (trace.HitPos - client:GetPos()):Angle()
		angles.r = 0
		angles.p = 0
		angles.y = angles.y + 180

		local entity = ents.Create("ix_bed")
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

		if (character:GetFaction() != FACTION_CITIZEN) then
			-- activator:Notify("Only Citizens can use the bed!")
			return
		end

		if (activator.ixIsSleeping) then
			return
		end

		-- Check if someone else is sleeping on this bed
		for _, client in ipairs(player.GetAll()) do
			if (client.ixIsSleeping and client.ixSleepBed == self) then
				-- activator:Notify("This bed is already occupied!")
				return
			end
		end

		-- Start sleeping!
		local PLUGIN = ix.plugin.Get("survival")
		if (PLUGIN and PLUGIN.PlayerStartSleeping) then
			PLUGIN:PlayerStartSleeping(activator, self)
		end
	end

	function ENT:OnRemove()
		local PLUGIN = ix.plugin.Get("survival")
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
		name:SetText("Bed")
		name:SizeToContents()

		local description = container:AddRow("description")
		description:SetText("Press [USE] to rest.")
		description:SizeToContents()
	end
end

properties.Add("set_bed_model", {
	MenuLabel = "Set Bed Model",
	Order = 999,
	MenuIcon = "icon16/picture.png",

	Filter = function(self, ent, ply)
		if (!IsValid(ent) or ent:GetClass() != "ix_bed") then return false end
		if (!ply:IsAdmin()) then return false end
		return true
	end,

	MenuOpen = function(self, option, ent, tr)
		local submenu = option:AddSubMenu()
		local models = {
			["Dirty Mattress 1"] = "models/props/gg_vietnam/dirty_mattress03.mdl",
			["Dirty Mattress 2"] = "models/props/hr_massive/survival_mattress/survival_mattress_01.mdl",
			["Dirty Mattress 3"] = "models/props/hr_massive/survival_mattress/survival_mattress_02.mdl",
			["Sleeping Bag"] = "models/props_equipment/sleeping_bag2.mdl",
			["Bed"]	= "models/props_interiors/bed.mdl",
		}
		for name, mdl in pairs(models) do
			submenu:AddOption(name, function()
				self:SetBedModel(ent, mdl)
			end)
		end
	end,

	Action = function(self, ent)
	end,

	SetBedModel = function(self, ent, mdl)
		self:MsgStart()
			net.WriteEntity(ent)
			net.WriteString(mdl)
		self:MsgEnd()
	end,

	Receive = function(self, length, ply)
		local ent = net.ReadEntity()
		if (!self:Filter(ent, ply)) then return end

		local model = net.ReadString()
		ent:SetModel(model)
		ent:PhysicsInit(SOLID_VPHYSICS)
		ent:SetSolid(SOLID_VPHYSICS)
		
		local phys = ent:GetPhysicsObject()
		if (IsValid(phys)) then
			phys:EnableMotion(false)
		end

		local PLUGIN = ix.plugin.Get("survival")
		if (PLUGIN and PLUGIN.SaveData) then
			PLUGIN:SaveData()
		end
	end
})
