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
			local faction = ix.faction.indices[char:GetFaction()]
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

local bleedingBlurIntensity = 0

function PLUGIN:Think()
	local ply = LocalPlayer()
	if (!IsValid(ply)) then return end

	-- Parasite blur (brief and occasional)
	if (self:HasBuff(ply, "parasites") and math.random(1, 500) == 1) then
		parasiteBlurEnd = CurTime() + math.random(2, 4)
	end

	-- Bleeding blur (smoothly increasing over time)
	if (self:HasBuff(ply, "bleeding")) then
		local bleedStart = ply:GetNW2Float("bleedStart", CurTime())
		local elapsed = CurTime() - bleedStart
		bleedingBlurIntensity = math.min(elapsed / 300, 1)
	else
		bleedingBlurIntensity = 0
	end
end

function PLUGIN:RenderScreenspaceEffects()
	local activeBlur = false
	local blurAmount = 0

	if (CurTime() < parasiteBlurEnd) then
		activeBlur = true
		blurAmount = 0.8
	end

	if (bleedingBlurIntensity > 0.05) then
		activeBlur = true
		blurAmount = math.max(blurAmount, 0.1 + bleedingBlurIntensity * 0.6)
	end

	if (activeBlur) then
		DrawMotionBlur(0.1, blurAmount, 0.01)
	end
end
