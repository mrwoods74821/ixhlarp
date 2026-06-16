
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
	local crosshairLerpX = 0
	local crosshairLerpY = 0
	local secondCrosshairAlpha = 0
	local crosshairAlpha = 40
	local secondCrosshairScale = 0
	local gunCrosshairSize = 35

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

	local function IsDoorLocked(ent)
		if (!IsValid(ent) or !ent:IsDoor()) then return false end

		local locked = ent:GetInternalVariable("m_bLocked")
		if (locked == true or locked == 1) then return true end

		if (ent:HasSpawnFlags(2048)) then return true end

		return false
	end

local BUTTON_MODELS = {
	["models/props_se/button_led.mdl"] = true,
	["models/props_combine/combinebutton.mdl"] = true,
	["models/props_mining/freightelevatorbutton02.mdl"] = true,
	["models/static/nmrih_metal_button.mdl"] = true,
	["models/props_se/elev_button_floor_static.mdl"] = true,
	["models/resonance/urban/combine_locks01.mdl"] = true
}

local function IsButtonModel(ent)
	if (!IsValid(ent)) then return false end
	local mdl = ent:GetModel()
	if (!mdl) then return false end
	return BUTTON_MODELS[mdl:lower()] == true
end

local function IsInteractable(ent)
	if (!IsValid(ent)) then return false end
	local class = ent:GetClass()

	if (class == "ix_item" or class == "ix_money" or class == "ix_shipment") then return true end
	if (ent:IsPlayer()) then return true end
	if (ent:IsNPC()) then return true end
	if (ent:IsDoor()) then
		return !IsDoorLocked(ent)
	end
	if (class == "func_button" or class == "func_rot_button" or class == "momentary_rot_button") then
		return true
	end
	if (IsButtonModel(ent)) then
		return true
	end
		if (class:find("ix_")) then return true end

		return false
	end

	local GUN_CROSSHAIR_MAT = Material("transcend/derma/Crosshair.png", "smooth")
	local GUN_CROSSHAIR_TINT = Color(140, 169, 255) -- multiplicative tint: desaturates the source texture's yellow hue to gray
	local GUN_CROSSHAIR_MIN_SIZE = 24
	local GUN_CROSSHAIR_MAX_SIZE = 52
	local GUN_CROSSHAIR_NEAR_DIST = 100
	local GUN_CROSSHAIR_FAR_DIST = 2000

	local function IsGun(weapon)
		if (!IsValid(weapon) or !weapon:IsWeapon()) then return false end
		if (weapon:GetClass() == "ix_hands") then return false end

		return weapon:GetPrimaryAmmoType() != -1
	end

	local function DrawFilledCircle(x, y, radius, color)
		draw.NoTexture()
		local seg = 32
		local step = math.rad(360 / seg)
		surface.SetDrawColor(color)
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

	local function DrawRing(x, y, innerRadius, outerRadius, color)
		draw.NoTexture()
		local seg = 32
		surface.SetDrawColor(color)
		for i = 0, seg - 1 do
			local a = math.rad(i * (360 / seg))
			local a2 = math.rad((i + 1) * (360 / seg))

			-- Triangle 1: inner_a -> inner_a2 -> outer_a2
			surface.DrawPoly({
				{ x = x + math.cos(a) * innerRadius, y = y + math.sin(a) * innerRadius },
				{ x = x + math.cos(a2) * innerRadius, y = y + math.sin(a2) * innerRadius },
				{ x = x + math.cos(a2) * outerRadius, y = y + math.sin(a2) * outerRadius }
			})

			-- Triangle 2: inner_a -> outer_a -> outer_a2
			surface.DrawPoly({
				{ x = x + math.cos(a) * innerRadius, y = y + math.sin(a) * innerRadius },
				{ x = x + math.cos(a) * outerRadius, y = y + math.sin(a) * outerRadius },
				{ x = x + math.cos(a2) * outerRadius, y = y + math.sin(a2) * outerRadius }
			})
		end
	end

	function PLUGIN:HUDPaint()
		local owner = LocalPlayer()
		if (!IsValid(owner) or !owner:Alive()) then return end

		if (IsValid(ix.gui.characterMenu) and !ix.gui.characterMenu:IsClosing() and ix.gui.characterMenu:IsVisible()) then
			return
		end

		if (IsValid(ix.gui.menu) and ix.gui.menu:GetCharacterOverview()) then
			return
		end

		local eyeAng = owner:EyeAngles()
		local camPos = owner:EyePos()

		local trace = util_TraceHull({
			start = camPos,
			endpos = camPos + eyeAng:Forward() * 65535,
			filter = owner,
			mask = bit.bor(MASK_SOLID, CONTENTS_DEBRIS, CONTENTS_PLAYERCLIP),
			mins = Vector(-2, -2, -2),
			maxs = Vector(2, 2, 2)
		})

		-- Determine main crosshair position
		local mainX, mainY
		if (trace.Hit) then
			local screenPos = trace.HitPos:ToScreen()
			if (screenPos.visible) then
				mainX = screenPos.x
				mainY = screenPos.y
			else
				mainX = ScrW() / 2
				mainY = ScrH() / 2
			end
		else
			mainX = ScrW() / 2
			mainY = ScrH() / 2
		end

		-- Check if looking at interactable entity within range
		local bInteractable = false
		local targetX, targetY = mainX, mainY
		local targetEnt = nil
		local dist = 0

		if (trace.Hit and IsValid(trace.Entity)) then
			dist = trace.HitPos:Distance(camPos)
			if (dist <= 100) then
				local ent = trace.Entity

				if (!IsInteractable(ent) and IsValid(ent:GetMoveParent())) then
					ent = ent:GetMoveParent()
				end

				if (IsInteractable(ent)) then
					bInteractable = true
					targetEnt = ent
					local entPos = ent:WorldSpaceCenter() or ent:GetPos()
					local entScreen = entPos:ToScreen()
					if (entScreen.visible) then
						targetX = entScreen.x
						targetY = entScreen.y
					end
				end
			end
		end

		-- Fallback: if no interactable was hit, search for button models near the trace endpoint
		if (!bInteractable) then
			local searchPos = trace.HitPos
			for _, v in ipairs(ents.FindInSphere(searchPos, 24)) do
				if (IsButtonModel(v)) then
					local vDist = v:GetPos():Distance(camPos)
					if (vDist <= 100) then
						bInteractable = true
						targetEnt = v
						local entPos = v:WorldSpaceCenter() or v:GetPos()
						local entScreen = entPos:ToScreen()
						if (entScreen.visible) then
							targetX = entScreen.x
							targetY = entScreen.y
						end
						break
					end
				end
			end
		end

		-- Determine if the player is holding a firearm
		local weapon = owner:GetActiveWeapon()
		local bGun = IsGun(weapon)

		-- Gun crosshair size: scales smoothly with distance to the aimed point
		if (bGun) then
			local aimDist = trace.Hit and trace.HitPos:Distance(camPos) or GUN_CROSSHAIR_FAR_DIST
			local frac = math.Clamp((aimDist - GUN_CROSSHAIR_NEAR_DIST) /
				(GUN_CROSSHAIR_FAR_DIST - GUN_CROSSHAIR_NEAR_DIST), 0, 1)
			local targetGunSize = GUN_CROSSHAIR_MIN_SIZE +
				(GUN_CROSSHAIR_MAX_SIZE - GUN_CROSSHAIR_MIN_SIZE) * frac
			gunCrosshairSize = Lerp(FrameTime() * 8, gunCrosshairSize, targetGunSize)
		end

		local bShowSecond = bInteractable

		-- Initialize lerp on first frame
		if (crosshairLerpX == 0 and crosshairLerpY == 0) then
			crosshairLerpX = mainX
			crosshairLerpY = mainY
		end

		-- Lerp main crosshair position toward target
		-- (guns always aim at the trace point; they never gravitate toward interactables)
		local lerpSpeed = FrameTime() * 12
		if (bInteractable and !bGun) then
			crosshairLerpX = Lerp(lerpSpeed, crosshairLerpX, targetX)
			crosshairLerpY = Lerp(lerpSpeed, crosshairLerpY, targetY)
		else
			crosshairLerpX = Lerp(lerpSpeed, crosshairLerpX, mainX)
			crosshairLerpY = Lerp(lerpSpeed, crosshairLerpY, mainY)
		end

		-- Main crosshair alpha
		local targetAlpha
		if (bGun) then
			-- Gun crosshair stays visible; the interact ring indicates interactables separately
			targetAlpha = 180
		else
			targetAlpha = bInteractable and 0 or 40
		end
		crosshairAlpha = Lerp(FrameTime() * 10, crosshairAlpha, targetAlpha)

		-- Draw main crosshair
		if (bGun) then
			surface.SetDrawColor(GUN_CROSSHAIR_TINT.r, GUN_CROSSHAIR_TINT.g, GUN_CROSSHAIR_TINT.b, crosshairAlpha)
			surface.SetMaterial(GUN_CROSSHAIR_MAT)
			local size = gunCrosshairSize
			surface.DrawTexturedRect(crosshairLerpX - size * 0.5, crosshairLerpY - size * 0.5, size, size)
		else
			local radius = 3
			surface.SetDrawColor(255, 255, 255, crosshairAlpha)

			local seg = 32
			local step = math.rad(360 / seg)
			for i = 0, seg - 1 do
				local a = math.rad(i * (360 / seg))
				local a2 = a + step
				surface.DrawPoly({
					{ x = crosshairLerpX, y = crosshairLerpY },
					{ x = crosshairLerpX + math.cos(a) * radius, y = crosshairLerpY + math.sin(a) * radius },
					{ x = crosshairLerpX + math.cos(a2) * radius, y = crosshairLerpY + math.sin(a2) * radius }
				})
			end
		end

		-- 2nd crosshair alpha + scale (smooth fade appearance)
		local targetSecondAlpha = bShowSecond and 200 or 0
		local targetSecondScale = bShowSecond and 1 or 0
		secondCrosshairAlpha = Lerp(FrameTime() * 10, secondCrosshairAlpha, targetSecondAlpha)
		secondCrosshairScale = Lerp(FrameTime() * 10, secondCrosshairScale, targetSecondScale)

		-- Draw 2nd crosshair if visible
		if (secondCrosshairAlpha > 1 and secondCrosshairScale > 0.01 and targetEnt and IsValid(targetEnt)) then
			local entPos = targetEnt:WorldSpaceCenter() or targetEnt:GetPos()
			local entScreen = entPos:ToScreen()

			if (entScreen.visible) then
				local cx, cy = entScreen.x, entScreen.y
				local pulse = (math.sin(CurTime() * 7) + 1) * 0.5
				local scale = secondCrosshairScale
				local innerRadius = (2 + pulse * 5) * scale
				local alpha = secondCrosshairAlpha * 0.75

				DrawRing(cx, cy, 10 * scale, 12 * scale, Color(255, 255, 255, alpha))
				DrawFilledCircle(cx, cy, innerRadius, Color(255, 255, 255, alpha))
			end
		end
	end
end
