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
				surface.SetDrawColor(233, 184, 81, 160)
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

local itemMoveSounds = {
	"foley/inventory/inv_move1.wav",
	"foley/inventory/inv_move2.wav",
	"foley/inventory/inv_move3.wav",
	"foley/inventory/inv_move4.mp3",
	"foley/inventory/inv_move5.mp3",
	"foley/inventory/inv_move6.mp3"
}

function Schema:GetItemMoveSound()
	return itemMoveSounds[math.random(1, #itemMoveSounds)]
end

netstream.Hook("PlaySound", function(sound)
	surface.PlaySound(sound)
end)

-- Receive notification that current character is being deleted
net.Receive("ixCurrentCharDeleted", function()
	LocalPlayer().ixDeletedCurrentChar = true

	if IsValid(ix.gui.characterMenu) and IsValid(ix.gui.characterMenu.mainPanel) then
		ix.gui.characterMenu.mainPanel.bUsingCharacter = false
		ix.gui.characterMenu.mainPanel:UpdateReturnButton()
	end
end)

-- Prevent death screen when deleting current character
hook.Add("Think", "ixhlarp_PreventDeathScreenOnCharDelete", function()
	local client = LocalPlayer()

	if client.ixDeletedCurrentChar then
		if IsValid(ix.gui.deathScreen) then
			ix.gui.deathScreen:Remove()
			ix.gui.deathScreen = nil
			client.ixDeletedCurrentChar = nil
		end
	end
end)

-- Receive notification to play character load sound
net.Receive("ixPlayCharacterLoadSound", function()
	surface.PlaySound("ui/hls_loading_enter.mp3")
end)

-- Force intro to always show when config is initialized.
-- NOTE: InitializedConfig fires multiple times per session (once at client
-- framework load via sh_config.lua:174, and again from the ixConfigList net
-- message via sh_config.lua:290). Without an idempotency guard, the second
-- fire resets ix.introComplete back to false AFTER the first intro has
-- already closed, causing a second intro to be created — and its OnRemove
-- plays the load-in cues (toggle + appear) a second time. The guard below
-- ensures the intro logic only runs on the very first fire.
function Schema:InitializedConfig()
	if (ix.introComplete ~= nil) then return end
	ix.introComplete = false

	timer.Simple(0.5, function()
		if (!IsValid(ix.gui.intro)) then
			vgui.Create("ixIntro")
		end
	end)
end

function Schema:LoadFonts()
	for i = 4, 32, 2 do
		// Title font
		surface.CreateFont("BlackwatchTitleFont" .. i, {
			font = "dinpro_bold",
			size = ScreenScaleH(i),
			weight = 0,
			antialias = true,
			extended = true
		})

		surface.CreateFont("BlackwatchTitleFontGlow" .. i, {
			font = "dinpro_bold",
			size = ScreenScaleH(i),
			weight = 0,
			antialias = true,
			extended = true,
			blursize = 4
		})
		
		// Subtitle font
		surface.CreateFont("BlackwatchSubTitleFont" .. i, {
			font = "dinpro_medium",
			size = ScreenScaleH(i),
			weight = 0,
			antialias = true
		})

		surface.CreateFont("BlackwatchSubTitleFontGlow" .. i, {
			font = "dinpro_medium",
			size = ScreenScaleH(i),
			weight = 0,
			antialias = true,
			blursize = 4
		})

		// Generic font
		surface.CreateFont("BlackwatchGenericFont" .. i, {
			font = "dinpro",
			size = ScreenScaleH(i),
			weight = 300,
			antialias = true,
			shadow = true
		})
	end
end

function Schema:ShouldPopulateEntityInfo(entity)
	return false
end

function Schema:ShouldDrawItemSize(item)
	return false
end
