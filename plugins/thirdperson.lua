
local PLUGIN = PLUGIN

PLUGIN.name = "Third Person"
PLUGIN.author = "dayflare"
PLUGIN.description = "Over-the-shoulder third person camera."

local Lerp = Lerp
local FrameTime = FrameTime
local LocalPlayer = LocalPlayer
local util_TraceHull = util.TraceHull
local util_TraceLine = util.TraceLine
local Vector = Vector

local CAMERA_DISTANCE = 50
local CAMERA_VERTICAL = 0
local CAMERA_HORIZONTAL = 20
local TRACE_MINS = Vector(-5, -5, -5)
local TRACE_MAXS = Vector(5, 5, 5)

function PLUGIN:CreateMove()
end

function PLUGIN:InputMouseApply()
end

function PLUGIN:Think()
end

if (CLIENT) then
	local function isHidden()
		return !ix.config.Get("thirdperson")
	end

	ix.option.Add("thirdpersonEnabled", ix.type.bool, false, {
		category = "thirdperson",
		hidden = isHidden,
		OnChanged = function(oldValue, value)
			hook.Run("ThirdPersonToggled", oldValue, value)
		end
	})

	concommand.Add("ix_togglethirdperson", function()
		local bEnabled = !ix.option.Get("thirdpersonEnabled", false)
		ix.option.Set("thirdpersonEnabled", bEnabled)
	end)

	local playerMeta = FindMetaTable("Player")

	function playerMeta:CanOverrideView()
		if (ix.option.Get("thirdpersonEnabled", false) and
			ix.config.Get("thirdperson") and
			IsValid(self) and
			self:GetCharacter() and
			self:Alive() and
			!IsValid(self:GetVehicle()) and
			!self:GetNetVar("actEnterAngle") and
			!IsValid(Entity(self:GetLocalVar("ragdoll", 0)))) then

			if (IsValid(ix.gui.characterMenu) and !ix.gui.characterMenu:IsClosing() and ix.gui.characterMenu:IsVisible()) then
				return false
			end

			if (IsValid(ix.gui.menu) and ix.gui.menu:GetCharacterOverview()) then
				return false
			end

			return true
		end

		return false
	end

	local crouchFactor = 0

	function PLUGIN:CalcView(client, origin, angles, fov)
		if (!client:CanOverrideView()) then return end
		if (LocalPlayer():GetViewEntity() != LocalPlayer()) then return end

		local ft = FrameTime()
		local bNoclip = client:GetMoveType() == MOVETYPE_NOCLIP

		if ((client:OnGround() and client:KeyDown(IN_DUCK)) or client:Crouching()) then
			crouchFactor = Lerp(ft * 5, crouchFactor, 1)
		else
			crouchFactor = Lerp(ft * 5, crouchFactor, 0)
		end

		local viewOrigin = client:GetPos() + client:GetViewOffset() -
			client:GetViewOffsetDucked() * 0.5 * crouchFactor

		local camStart = viewOrigin +
			angles:Up() * CAMERA_VERTICAL +
			angles:Right() * CAMERA_HORIZONTAL

		local camEnd = camStart - angles:Forward() * CAMERA_DISTANCE

		local camPos = util_TraceHull({
			start = camStart,
			endpos = camEnd,
			filter = client,
			ignoreworld = bNoclip,
			mins = TRACE_MINS,
			maxs = TRACE_MAXS
		}).HitPos

		return {
			origin = camPos,
			angles = angles + client:GetViewPunchAngles(),
			fov = fov
		}
	end

	function PLUGIN:ShouldDrawLocalPlayer()
		if (LocalPlayer():GetViewEntity() == LocalPlayer() and !IsValid(LocalPlayer():GetVehicle())) then
			return LocalPlayer():CanOverrideView()
		end
	end

	local crosshairAlpha = 0

	local function IsInteractable(ent)
		if (!IsValid(ent)) then return false end
		local class = ent:GetClass()

		if (class == "ix_item" or class == "ix_money" or class == "ix_shipment") then return true end
		if (ent:IsDoor()) then return true end
		if (ent:IsPlayer()) then return true end
		if (ent:IsNPC()) then return true end
		if (string.find(class, "^prop_") and ent:GetMaxHealth() > 0) then return true end
		if (ent:GetClass():find("ix_")) then return true end

		return false
	end

	function PLUGIN:HUDPaint()
		local owner = LocalPlayer()
		if (!owner:CanOverrideView()) then return end

		local eyeAng = owner:EyeAngles()
		local camPos = owner:EyePos()
		local trace = util_TraceLine({
			start = camPos,
			endpos = camPos + eyeAng:Forward() * 65535,
			filter = owner
		})

		if (!trace.Hit) then return end

		local screenPos = trace.HitPos:ToScreen()
		if (!screenPos.visible) then return end

		local bInteractable = IsInteractable(trace.Entity)
		local targetAlpha = 40

		if (bInteractable) then
			local dist = trace.HitPos:Distance(camPos)
			local t = math.Clamp(1 - (dist / 150), 0, 1)
			targetAlpha = 40 + 215 * t
		end

		crosshairAlpha = Lerp(FrameTime() * 8, crosshairAlpha, targetAlpha)

		local x, y = screenPos.x, screenPos.y
		local radius = 3

		surface.SetDrawColor(255, 255, 255, crosshairAlpha)

		local seg = 32
		local step = math.rad(360 / seg)
		for i = 0, seg - 1 do
			local a = math.rad(i * (360 / seg))
			local a2 = a + step
			surface.DrawPoly({
				{ x = x, y = y },
				{ x = x + math.cos(a) * radius, y = y + math.sin(a) * radius },
				{ x = x + math.cos(a2) * radius, y = y + math.sin(a2) * radius }
			})
		end
	end
end
