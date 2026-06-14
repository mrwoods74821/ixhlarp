local PLUGIN = PLUGIN

local bloodOverlay = Material("overlays/blood_vignette.png")
local bloodOverlayVort = Material("overlays/blood_vignette_xen.png")
local parasiteBlurEnd = 0

-- Bleeding overlay state
local bleedingAlpha = 0
local bleedingFadeSpeed = 1.5 -- seconds to fully fade in/out
local pulseSpeed = 2.5 -- seconds per full pulse cycle
local pulseMinAlpha = 140 -- minimum opacity during pulse
local pulseMaxAlpha = 220 -- maximum opacity during pulse

function PLUGIN:HUDPaint()
	local ply = LocalPlayer()
	if (!IsValid(ply)) then return end

	-- Bleeding overlay
	local hasBleeding = self:HasBuff(ply, "bleeding")

	-- Smooth fade in/out
	local targetAlpha = hasBleeding and 1 or 0
	local fadeDelta = FrameTime() / bleedingFadeSpeed

	if (bleedingAlpha < targetAlpha) then
		bleedingAlpha = math.min(bleedingAlpha + fadeDelta, 1)
	elseif (bleedingAlpha > targetAlpha) then
		bleedingAlpha = math.max(bleedingAlpha - fadeDelta, 0)
	end

	if (bleedingAlpha > 0) then
		local char = ply:GetCharacter()
		local isVort = false
		if (char) then
			local faction = ix.faction.GetByID(char:GetFaction())
			isVort = faction and faction.name == "Vortigaunt"
		end

		local mat = isVort and bloodOverlayVort or bloodOverlay
		if (!mat:IsError()) then
			-- Slow pulse oscillation
			local pulse = math.sin(CurTime() * math.pi * 2 / pulseSpeed) * 0.5 + 0.5
			local baseAlpha = Lerp(pulse, pulseMinAlpha, pulseMaxAlpha)
			local finalAlpha = baseAlpha * bleedingAlpha

			surface.SetMaterial(mat)
			surface.SetDrawColor(255, 255, 255, finalAlpha)
			surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
		end
	end
end

function PLUGIN:Think()
	local ply = LocalPlayer()
	if (!IsValid(ply)) then return end

	-- Parasite blur (brief and occasional)
	if (self:HasBuff(ply, "parasites") and math.random(1, 500) == 1) then
		parasiteBlurEnd = CurTime() + math.random(2, 4)
	end
end

function PLUGIN:RenderScreenspaceEffects()
	if (CurTime() < parasiteBlurEnd) then
		DrawMotionBlur(0.1, 0.8, 0.01)
	end
end
