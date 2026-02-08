
-- 3D2D Title Image Panel
-- Displays the Transcend title image at a fixed world position

local PANEL = {}

-- Configuration
local TITLE_POS = Vector(5452, 9450, 2850) -- moved backward
local TITLE_ANG = Angle(0, 45, 90) -- pitch, yaw, roll - roll 90 makes it stand upright
local TITLE_SCALE = 0.2 -- Adjust this to make the image larger or smaller (increased for visibility)
local IMAGE_WIDTH = 1920
local IMAGE_HEIGHT = 352

-- Material for the title image
local titleMaterial

function PANEL:Init()
	-- Load the title image material
	titleMaterial = Material("transcend/transcend-title.png", "smooth noclamp")
	
	-- Check if material loaded successfully
	if titleMaterial:IsError() then
		print("[ixhlarp] ERROR: Failed to load title image material: transcend/transcend-title.png")
		print("[ixhlarp] Make sure the image is located at: garrysmod/materials/transcend/transcend-title.png")
	else
		print("[ixhlarp] Successfully loaded title image material")
	end
	
	-- Set panel to be invisible (we're only using it for the hook)
	self:SetSize(0, 0)
	self:SetPos(0, 0)
	self:SetPaintedManually(true)
end

function PANEL:Think()
	-- Add any update logic here if needed
end

function PANEL:Paint(w, h)
	-- We don't paint anything in 2D space
	return false
end

-- Global rendering function
local function RenderTitleImage()
	if !titleMaterial or titleMaterial:IsError() then
		return
	end
	
	-- Start 3D rendering context, then 3D2D
	cam.Start3D()
		-- Render back side (180 degrees opposite from original angle)
		local backAng = Angle(TITLE_ANG.p, TITLE_ANG.y + 180, TITLE_ANG.r)
		cam.Start3D2D(TITLE_POS, backAng, TITLE_SCALE)
			-- Set the material
			surface.SetMaterial(titleMaterial)
			surface.SetDrawColor(255, 255, 255, 255)
			
			-- Draw the textured rectangle
			surface.DrawTexturedRect(0, 0, IMAGE_WIDTH, IMAGE_HEIGHT)
		cam.End3D2D()
	cam.End3D()
end

-- Hook into the rendering pipeline
hook.Add("PostDrawOpaqueRenderables", "ixTitleImage3D2D", function()
	if !titleMaterial or titleMaterial:IsError() then 
		return 
	end
	
	RenderTitleImage()
end)

vgui.Register("ixTitle3D2D", PANEL, "DPanel")

-- Create the panel automatically when this file loads
timer.Simple(0.1, function()
	if IsValid(ix.gui.title3D2D) then
		ix.gui.title3D2D:Remove()
	end
	
	ix.gui.title3D2D = vgui.Create("ixTitle3D2D")
	print("[ixhlarp] Title 3D2D panel initialized")
end)
