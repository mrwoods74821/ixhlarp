local PLUGIN = PLUGIN

local bloodOverlay = Material("overlays/blood_vignette.png")
local bloodOverlayVort = Material("overlays/blood_vignette_xen.png")
local parasiteBlurEnd = 0

function PLUGIN:HUDPaint()
	local ply = LocalPlayer()
	if (!IsValid(ply)) then return end

	-- Bleeding overlay
	if (self:HasBuff(ply, "bleeding")) then
		local char = ply:GetCharacter()
		local isVort = false
		if (char) then
			local faction = ix.faction.GetByID(char:GetFaction())
			isVort = faction and faction.name == "Vortigaunt"
		end

		local mat = isVort and bloodOverlayVort or bloodOverlay
		if (!mat:IsError()) then
			surface.SetMaterial(mat)
			surface.SetDrawColor(255, 255, 255, 200)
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
