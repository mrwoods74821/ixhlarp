-- ix_factionterminal
-- A placeable Combine console (models/hla_combine_props/combine_console_main_1)
-- that lets a loaded character switch factions in place. Mirrors the structure
-- of helix's ix_vendor: shared ENT.* declaration + SERVER Use/SpawnFunction +
-- CLIENT Draw/OnPopulateEntityInfo, with the menu opened over a net message.
--
-- The plugin loader picks this file up automatically from
-- plugins/factionterminals/entities/entities/ (see sh_plugin.lua line 50,
-- ix.plugin.LoadEntities), exactly like the vendor plugin's entity folder.

ENT.Type = "anim"
ENT.PrintName = "Faction Terminal"
ENT.Category = "Helix"
ENT.Spawnable = true
ENT.AdminOnly = true
ENT.bNoPersist = true

function ENT:SetupDataTables()
	self:NetworkVar("String", 0, "DisplayName")
end

function ENT:Initialize()
	if (SERVER) then
		self:SetModel("models/hla_combine_props/combine_console_main_1.mdl")
		self:SetUseType(SIMPLE_USE)
		self:SetMoveType(MOVETYPE_NONE)
		self:DrawShadow(true)
		self:InitPhysObj()

		self:SetDisplayName("Faction Terminal")
	end
end

-- Frozen box physics matching the vendor's approach: a static prop console.
function ENT:InitPhysObj()
	local mins, maxs = self:GetAxisAlignedBoundingBox()
	local bPhysObjCreated = self:PhysicsInitBox(mins, maxs)

	if (bPhysObjCreated) then
		local physObj = self:GetPhysicsObject()
		physObj:EnableMotion(false)
		physObj:Sleep()
	end
end

function ENT:GetAxisAlignedBoundingBox()
	local mins, maxs = self:GetModelBounds()
	mins = Vector(mins.x, mins.y, 0)
	mins, maxs = self:GetRotatedAABB(mins, maxs)

	return mins, maxs
end

if (SERVER) then
	local PLUGIN = PLUGIN

	function ENT:SpawnFunction(client, trace)
		local angles = (trace.HitPos - client:GetPos()):Angle()
		angles.r = 0
		angles.p = 0
		angles.y = angles.y + 180

		local entity = ents.Create("ix_factionterminal")
		entity:SetPos(trace.HitPos)
		entity:SetAngles(angles)
		entity:Spawn()

		PLUGIN:SaveData()

		return entity
	end

	function ENT:Use(activator)
		if (!IsValid(activator) or !activator:IsPlayer()) then
			return
		end

		local character = activator:GetCharacter()

		if (!character) then
			return
		end

		if (!hook.Run("CanUseFactionTerminal", activator, self)) then
			activator:NotifyLocalized("ftCannotUse")
			return
		end

		-- Open the menu. The client rebuilds the eligible-faction list itself via
		-- the shared GetTerminalFactions helper; the server re-validates the
		-- selection on ixFactionTerminalSelect, so the list can't be spoofed.
		net.Start("ixFactionTerminalOpen")
			net.WriteEntity(self)
		net.Send(activator)
	end
else
	-- 2D3D screen placement on the console. The panel (ixFactionTerminal) is a
	-- plain Panel rendered here via PaintManual; clicks come from the player's
	-- crosshair raycast against this plane (see Think). These constants locate
	-- the panel on the console's screen surface — ADJUST BY EYE in-game; the
	-- combine_console_main_1 model's actual screen bounds can't be read offline.
	-- local-space offset to the screen. Because SCREEN_ANG tilts the panel ~45° on
	-- roll, "move down the screen without drifting forward/back" requires moving
	-- X and Z together (the panel's surface-down axis is diagonal in local space).
	local SCREEN_OFFSET = Vector(9, -8.5, 51)  -- local-space offset to the screen
	local SCREEN_ANG = Angle(0, 90, 45)        -- orient the 2D3D plane to the screen
	local SCREEN_SCALE = 0.05                 -- world units per panel pixel
	local USE_RANGE = 150                     -- auto-close range (under the server's 192)

	-- Returns the active ixFactionTerminal panel IF it belongs to this entity,
	-- else nil. The panel is created on ixFactionTerminalOpen and keyed to the
	-- entity it was opened on; only that entity renders/interacts with it.
	local function GetActivePanel(self)
		local panel = ix.gui.factionTerminal
		if (IsValid(panel) and panel.entity == self) then
			return panel
		end
	end

	function ENT:Draw()
		self:DrawModel()

		local panel = GetActivePanel(self)
		if (!panel) then return end

		-- only draw the screen when the player is close enough to read it
		local client = LocalPlayer()
		if (client:GetPos():DistToSqr(self:GetPos()) > USE_RANGE * USE_RANGE) then
			return
		end

		local pos = self:LocalToWorld(SCREEN_OFFSET)
		local ang = self:LocalToWorldAngles(SCREEN_ANG)

		cam.Start3D()
			cam.Start3D2D(pos, ang, SCREEN_SCALE)
				panel:SetPos(0, 0)
				panel:PaintManual()

				-- crosshair cursor: a small dot where the player is aiming
				if (self.cursorHit) then
					local cx, cy = self.cursorX, self.cursorY
					surface.SetDrawColor(255, 255, 255, 200)
					draw.NoTexture()
					surface.DrawRect(cx - 3, cy - 3, 6, 6)
				end
			cam.End3D2D()
		cam.End3D()
	end

	function ENT:Think()
		local panel = GetActivePanel(self)
		if (!panel) then return end

		local client = LocalPlayer()

		-- auto-close when the player walks away or the terminal is gone
		if (!IsValid(client) or client:GetPos():DistToSqr(self:GetPos()) > USE_RANGE * USE_RANGE) then
			panel:Remove()
			return
		end

		-- raycast the aim onto the 2D3D plane
		local planeOrigin = self:LocalToWorld(SCREEN_OFFSET)
		local planeAng = self:LocalToWorldAngles(SCREEN_ANG)
		local planeNormal = planeAng:Forward()
		local planeRight = planeAng:Right()
		local planeUp = planeAng:Up()

		local rayStart = client:GetShootPos()
		local rayDir = client:GetAimVector()
		local worldHit = util.IntersectRayWithPlane(rayStart, rayDir, planeOrigin, planeNormal)

		self.cursorHit = false
		local button -- the button under the cursor, or nil

		-- IntersectRayWithPlane returns the world-space hit Vector (or nil)
		if (worldHit) then
			-- only accept hits on the front face the player is actually facing
			if (rayDir:Dot(planeNormal) < 0) then
				-- convert the world hit into panel-local pixels. In cam.Start3D2D,
				-- screen +X is ang:Right() and screen +Y (down) is -ang:Up().
				local rel = worldHit - planeOrigin
				local px = rel:Dot(planeRight) / SCREEN_SCALE
				local py = -rel:Dot(planeUp) / SCREEN_SCALE

				if (px >= 0 and px <= panel:GetWide() and py >= 0 and py <= panel:GetTall()) then
					self.cursorX = px
					self.cursorY = py
					self.cursorHit = true

					button = panel:GetButtonAt(px, py)
				end
			end
		end

		-- update hover state on every button so Paint can brighten the aimed one
		-- (and clear the previous one when the cursor has moved off it)
		for _, b in ipairs(panel.buttons) do
			b.hover = (b == button)
		end

		-- edge-detect a fresh left click
		local mouseDown = input.IsMouseDown(MOUSE_LEFT)
		if (button and mouseDown and !self.clickHandled) then
			self.clickHandled = true
			panel:ClickButton(button)
		end

		if (!mouseDown) then
			self.clickHandled = false
		end
	end

	function ENT:OnRemove()
		local panel = GetActivePanel(self)
		if (panel) then
			panel:Remove()
		end
	end

	ENT.PopulateEntityInfo = true

	function ENT:OnPopulateEntityInfo(container)
		local name = container:AddRow("name")
		name:SetImportant()
		name:SetText(self:GetDisplayName())
		name:SizeToContents()

		local description = container:AddRow("description")
		description:SetText("Press [USE] to switch faction")
		description:SizeToContents()
	end
end
