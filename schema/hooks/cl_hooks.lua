-- Create Arial-based fonts for character menu
surface.CreateFont("ixArialMenuButtonFont", {
	font = "Arial",
	size = 28,
	weight = 600,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixArialMediumFont", {
	font = "Arial",
	size = 22,
	weight = 500,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixArialSmallFont", {
	font = "Arial",
	size = 18,
	weight = 400,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixArialSmallTitleFont", {
	font = "Arial",
	size = 24,
	weight = 600,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixArialMediumLightFont", {
	font = "Arial",
	size = 20,
	weight = 400,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixCreditsFont", {
	font = "Arial",
	size = 24,
	weight = 500,
	antialias = true,
	shadow = false
})

surface.CreateFont("ixCreditsLogoFont", {
	font = "Arial",
	size = 32,
	weight = 700,
	antialias = true,
	shadow = false
})

function Schema:BuildBusinessMenu()
	return false
end

function Schema:ShouldDrawCrosshair()
    return false
end

function Schema:CanDrawAmmoHUD()
    return false
end

-- Disable Helix HUD bars (health, stamina, etc.)
function Schema:ShouldHideBars()
    return true
end

function Schema:OnSpawnMenuOpen()
    if not LocalPlayer():GetCharacter():HasFlags("S") then
        return false
    end
end

function Schema:ContextMenuOpen()
    if not LocalPlayer():GetCharacter():HasFlags("s") then
        return false
    end
end

function Schema:PopulateHelpMenu(tabs)
	tabs["voices"] = function(container)
		local classes = {}

		for k, v in pairs(Schema.voices.classes) do
			if (v.condition(LocalPlayer())) then
				classes[#classes + 1] = k
			end
		end

		if (#classes < 1) then
			local info = container:Add("DLabel")
			info:SetFont("ixArialSmallFont")
			info:SetText("You do not have access to any voice lines!")
			info:SetContentAlignment(5)
			info:SetTextColor(color_white)
			info:SetExpensiveShadow(1, color_black)
			info:Dock(TOP)
			info:DockMargin(0, 0, 0, 8)
			info:SizeToContents()
			info:SetTall(info:GetTall() + 16)

			info.Paint = function(_, width, height)
				surface.SetDrawColor(ColorAlpha(derma.GetColor("Error", info), 160))
				surface.DrawRect(0, 0, width, height)
			end

			return
		end

		table.sort(classes, function(a, b)
			return a < b
		end)

		for _, class in ipairs(classes) do
			local category = container:Add("Panel")
			category:Dock(TOP)
			category:DockMargin(0, 0, 0, 8)
			category:DockPadding(8, 8, 8, 8)
			category.Paint = function(_, width, height)
				surface.SetDrawColor(Color(0, 0, 0, 66))
				surface.DrawRect(0, 0, width, height)
			end

			local categoryLabel = category:Add("DLabel")
			categoryLabel:SetFont("ixArialMediumLightFont")
			categoryLabel:SetText(class:upper())
			categoryLabel:Dock(FILL)
			categoryLabel:SetTextColor(color_white)
			categoryLabel:SetExpensiveShadow(1, color_black)
			categoryLabel:SizeToContents()
			category:SizeToChildren(true, true)

			for command, info in SortedPairs(self.voices.stored[class]) do
				local title = container:Add("DLabel")
				title:SetFont("ixArialMediumLightFont")
				title:SetText(command:upper())
				title:Dock(TOP)
				title:SetTextColor(ix.config.Get("color"))
				title:SetExpensiveShadow(1, color_black)
				title:SizeToContents()

				local description = container:Add("DLabel")
				description:SetFont("ixArialSmallFont")
				description:SetText(info.text)
				description:Dock(TOP)
				description:SetTextColor(color_white)
				description:SetExpensiveShadow(1, color_black)
				description:SetWrap(true)
				description:SetAutoStretchVertical(true)
				description:SizeToContents()
				description:DockMargin(0, 0, 0, 8)
			end
		end
	end
end

netstream.Hook("PlaySound", function(sound)
	surface.PlaySound(sound)
end)

-- Static camera view for character menu
hook.Add("CalcView", "ixhlarp_StaticCamera", function(client, origin, angles, fov)
	if (IsValid(ix.gui.characterMenu) and !ix.gui.characterMenu:IsClosing()) then
		-- Use a fixed position in front of the UI
		local uiOrigin = Vector(5145.236328, 9503.952148, 2737.831543)
		local camOrigin = uiOrigin + Vector(0, -100, 50)
		local camAngles = (uiOrigin - camOrigin):Angle()
		
		-- Return static camera with NO mouse movement
		local view = {}
		view.origin = camOrigin
		view.angles = camAngles
		view.fov = fov or 75
		view.drawviewer = false
		
		return view
	end
end)

-- Receive notification that current character is being deleted
net.Receive("ixCurrentCharDeleted", function()
	-- Set the flag immediately before death happens
	LocalPlayer().ixDeletedCurrentChar = true
	
	-- Update the return button to show DISCONNECT
	if IsValid(ix.gui.characterMenu) and IsValid(ix.gui.characterMenu.mainPanel) then
		ix.gui.characterMenu.mainPanel.bUsingCharacter = false
		ix.gui.characterMenu.mainPanel:UpdateReturnButton()
	end
end)

-- Prevent death screen when deleting current character
-- This runs in Think to catch the death screen as soon as it's created
hook.Add("Think", "ixhlarp_PreventDeathScreenOnCharDelete", function()
	local client = LocalPlayer()
	
	-- Check if we have the flag set and death screen exists
	if client.ixDeletedCurrentChar then
		if IsValid(ix.gui.deathScreen) then
			-- Remove the death screen immediately
			ix.gui.deathScreen:Remove()
			ix.gui.deathScreen = nil
			
			-- Clear the flag now that we've handled it
			client.ixDeletedCurrentChar = nil
		end
	end
end)

-- Receive notification to play character load sound
net.Receive("ixPlayCharacterLoadSound", function()
	surface.PlaySound("ui/hls_loading_enter.mp3")
end)

-- Force intro to always show when config is initialized
function Schema:InitializedConfig()
	-- Set flag to prevent character menu sound from playing
	ix.introComplete = false
	
	-- Always create the intro, regardless of showIntro setting
	timer.Simple(0.5, function()
		if (!IsValid(ix.gui.intro)) then
			vgui.Create("ixIntro")
		end
	end)
end