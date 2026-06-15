
local animationTime = 1

-- Custom 3D2D Button
local BUTTON = {}

function BUTTON:Init()
	self.hovered = false
	self.text = ""
	self.textColor = Color(255, 230, 150)
	self.hoverColor = Color(255, 255, 255)
end

function BUTTON:SetText(text)
	self.text = text
end

function BUTTON:SetHovered(hovered)
	self.hovered = hovered
end

function BUTTON:Paint(width, height)
	local color = self.hovered and self.hoverColor or self.textColor
	
	-- Draw hover highlight (full semi-transparent rectangle)
	if self.hovered then
		surface.SetDrawColor(233, 184, 81, 100)
		surface.DrawRect(0, 0, width, height)
	end
	
	-- Draw text
	draw.SimpleText(self.text, "ixArialMenuButtonFont", width - 10, height / 2, color, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
end

vgui.Register("ix3D2DButton", BUTTON, "DPanel")

-- character menu panel
DEFINE_BASECLASS("ixSubpanelParent")
local PANEL = {}

function PANEL:Init()
	self:SetSize(self:GetParent():GetSize())
	self:SetPos(0, 0)

	self.childPanels = {}
	self.subpanels = {}
	self.activeSubpanel = ""

	self.currentDimAmount = 0
	self.currentY = 0
	self.currentScale = 1
	self.currentAlpha = 255
	self.targetDimAmount = 255
	self.targetScale = 0.9
end

function PANEL:Dim(length, callback)
	length = length or animationTime
	self.currentDimAmount = 0

	self:CreateAnimation(length, {
		target = {
			currentDimAmount = self.targetDimAmount,
			currentScale = self.targetScale
		},
		easing = "outCubic",
		OnComplete = callback
	})

	self:OnDim()
end

function PANEL:Undim(length, callback)
	length = length or animationTime
	self.currentDimAmount = self.targetDimAmount

	self:CreateAnimation(length, {
		target = {
			currentDimAmount = 0,
			currentScale = 1
		},
		easing = "outCubic",
		OnComplete = callback
	})

	self:OnUndim()
end

function PANEL:OnDim()
end

function PANEL:OnUndim()
end

function PANEL:Paint(width, height)
end

vgui.Register("ixCharMenuPanel", PANEL, "ixSubpanelParent")

-- character menu main button list
PANEL = {}

function PANEL:Init()
	self:SetWide(450)
	self:SetTall(500)
end

function PANEL:Add(name)
	local panel = vgui.Create(name, self)
	panel:Dock(TOP)
	panel:SetTall(60)
	panel:DockMargin(0, 0, 0, 10)

	return panel
end

vgui.Register("ixCharMenuButtonList", PANEL, "EditablePanel")

-- main character menu panel
PANEL = {}

AccessorFunc(PANEL, "bUsingCharacter", "UsingCharacter", FORCE_BOOL)

function PANEL:Init()
	local parent = self:GetParent()
	self.bUsingCharacter = LocalPlayer().GetCharacter and LocalPlayer():GetCharacter()
	self.buttons = {}

	-- button list
	self.mainButtonList = self:Add("ixCharMenuButtonList")
	self.mainButtonList:SetPos(100, 50) -- Offset from left

	-- continue button (return to game) - shown first when using character
	self.returnButton = self.mainButtonList:Add("ix3D2DButton")
	self.returnButton:SetText("CONTINUE")
	self.returnButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_close.wav")
		parent:Close()
	end
	table.insert(self.buttons, self.returnButton)

	-- create character button
	self.createButton = self.mainButtonList:Add("ix3D2DButton")
	self.createButton:SetText("CREATE CHARACTER")
	self.createButton.DoClick = function()
		local maximum = hook.Run("GetMaxPlayerCharacter", LocalPlayer()) or ix.config.Get("maxCharacters", 5)
		if (#ix.characters >= maximum) then
			self:GetParent():ShowNotice(3, L("maxCharacters"))
			return
		end

		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		-- Show character creation panel beside main menu
		parent.showingCharCreatePanel = true
		parent.newCharacterPanel:Show()
		
		-- Ensure cursor stays hidden
		parent:SetCursor("blank")
		vgui.GetWorldPanel():SetCursor("blank")
	end
	table.insert(self.buttons, self.createButton)

	-- load character button
	self.loadButton = self.mainButtonList:Add("ix3D2DButton")
	self.loadButton:SetText("LOAD CHARACTER")
	self.loadButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		-- Show character load panel beside main menu (even if no characters)
		parent.showingCharLoadPanel = true
		parent.loadCharacterPanel:Show()
		
		-- Ensure cursor stays hidden
		parent:SetCursor("blank")
		vgui.GetWorldPanel():SetCursor("blank")
	end
	table.insert(self.buttons, self.loadButton)

	-- community button
	local extraButton = self.mainButtonList:Add("ix3D2DButton")
	extraButton:SetText("COMMUNITY")
	extraButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		parent:ShowCommunityPopup()
	end
	table.insert(self.buttons, extraButton)
	
	-- credits button
	self.creditsButton = self.mainButtonList:Add("ix3D2DButton")
	self.creditsButton:SetText("CREDITS")
	self.creditsButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		parent:ShowCreditsPopup()
	end
	table.insert(self.buttons, self.creditsButton)
	
	-- disconnect button (shown last)
	self.disconnectButton = self.mainButtonList:Add("ix3D2DButton")
	self.disconnectButton:SetText("DISCONNECT")
	self.disconnectButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_close.wav")
		RunConsoleCommand("disconnect")
	end
	table.insert(self.buttons, self.disconnectButton)
	
	-- Update button visibility
	self:UpdateReturnButton()
end

function PANEL:UpdateReturnButton(bValue)
	if (bValue != nil) then
		self.bUsingCharacter = bValue
	end

	-- Check if player has reached max characters
	local maximum = hook.Run("GetMaxPlayerCharacter", LocalPlayer()) or ix.config.Get("maxCharacters", 5)
	local hasMaxCharacters = #ix.characters >= maximum
	local hasNoCharacters = #ix.characters == 0
	
	-- Hide CREATE CHARACTER button if at max
	if IsValid(self.createButton) then
		self.createButton:SetVisible(!hasMaxCharacters)
	end
	
	-- Hide LOAD CHARACTER button if no characters
	if IsValid(self.loadButton) then
		self.loadButton:SetVisible(!hasNoCharacters)
	end

	-- Show RETURN and DISCONNECT when using character, hide RETURN and show DISCONNECT when not
	if self.bUsingCharacter then
		-- Using character: show both RETURN and DISCONNECT, make menu taller
		self.returnButton:SetVisible(true)
		self.disconnectButton:SetVisible(true)
		self.mainButtonList:SetTall(570) -- Extend height to fit extra button
	else
		-- Not using character: hide RETURN, show only DISCONNECT
		self.returnButton:SetVisible(false)
		self.disconnectButton:SetVisible(true)
		self.mainButtonList:SetTall(500) -- Normal height
	end
end

function PANEL:OnDim()
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
end

function PANEL:OnUndim()
	self:SetMouseInputEnabled(true)
	self:SetKeyboardInputEnabled(true)
	self.bUsingCharacter = LocalPlayer().GetCharacter and LocalPlayer():GetCharacter()
	self:UpdateReturnButton()
end

function PANEL:Paint(width, height)
	-- Background panel matching the image
	surface.SetDrawColor(40, 30, 10, 220) -- Dark brownish background
	surface.DrawRect(0, 0, width, height)

	-- Check focus state for all golden elements
	local parent = self:GetParent()
	local isFocused = IsValid(parent) and !parent.showingCommunityPanel and !parent.showingCharCreatePanel and !parent.showingCharLoadPanel

	-- Top yellow bar
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	surface.DrawRect(0, 0, width, 12)
	
	-- Horizontal lines/strips
	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, height, 80 do
		surface.DrawRect(0, i, width, 40)
	end

	-- Animated scanlines that move down (golden tint)
	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(isFocused and 80 or 70, isFocused and 60 or 50, isFocused and 20 or 18, 30)
	for i = 0, height, 2 do
		surface.DrawRect(0, i + scanlineOffset, width, 1)
	end

	-- Subtle screen flicker effect (warm tint)
	local flickerIntensity = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flickerIntensity, 0, 10))
	surface.DrawRect(0, 0, width, height)

	-- Animated horizontal scan bar that moves slowly (golden glow)
	local scanBarY = (CurTime() * 50) % (height + 100) - 50
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 8)
	surface.DrawRect(0, scanBarY, width, 3)

	-- Extremely subtle grain effect
	draw.NoTexture()
	for i = 1, math.floor(width * height * 0.0003) do
		local grainX = math.random(0, width)
		local grainY = math.random(0, height)
		local grainAlpha = math.random(3, 8)
		surface.SetDrawColor(255, 230, 150, grainAlpha)
		surface.DrawRect(grainX, grainY, 1, 1)
	end

	-- Corner frame decorations
	local cornerSize = 40
	local cornerThick = 3
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	
	-- Top-left corner
	surface.DrawRect(0, 0, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(0, 0, cornerThick, cornerSize) -- Vertical
	
	-- Top-right corner
	surface.DrawRect(width - cornerSize, 0, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(width - cornerThick, 0, cornerThick, cornerSize) -- Vertical
	
	-- Bottom-left corner
	surface.DrawRect(0, height - cornerThick, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(0, height - cornerSize, cornerThick, cornerSize) -- Vertical
	
	-- Bottom-right corner
	surface.DrawRect(width - cornerSize, height - cornerThick, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(width - cornerThick, height - cornerSize, cornerThick, cornerSize) -- Vertical
end

vgui.Register("ixCharMenuMain", PANEL, "ixCharMenuPanel")

-- community popup panel
PANEL = {}

function PANEL:Init()
	self:SetWide(600)
	self:SetTall(300)
	
	self.communityURL = ix.config.Get("communityURL", "https://nebulous.cloud")
	self.buttons = {}
	
	-- Create buttons
	local buttonWidth = 280
	local buttonHeight = 60
	local spacing = 40
	local totalWidth = (buttonWidth * 2) + spacing
	local startX = (600 - totalWidth) / 2
	local buttonY = 180
	
	-- Yes button
	local url = self.communityURL -- Store URL in local scope
	self.yesButton = vgui.Create("ix3D2DButton", self)
	self.yesButton:SetSize(buttonWidth, buttonHeight)
	self.yesButton:SetPos(startX, buttonY)
	self.yesButton:SetText("YES")
	self.yesButton.textColor = Color(255, 230, 150)
	self.yesButton.hoverColor = Color(255, 255, 255)
	self.yesButton.Paint = function(this, w, h)
		local color = this.hovered and this.hoverColor or this.textColor
		
		-- Draw hover highlight (full semi-transparent rectangle)
		if this.hovered then
			surface.SetDrawColor(233, 184, 81, 100)
			surface.DrawRect(0, 0, w, h)
		end
		
		-- Draw text
		draw.SimpleText(this.text, "ixArialMenuButtonFont", w / 2, h / 2, 
			color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.yesButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		gui.OpenURL(url) -- Open URL immediately
		timer.Simple(0.1, function()
			if IsValid(self) and IsValid(self:GetParent()) then
				self:GetParent():CloseCommunityPanel()
			end
		end)
	end
	table.insert(self.buttons, self.yesButton)
	
	-- Nope button
	self.nopeButton = vgui.Create("ix3D2DButton", self)
	self.nopeButton:SetSize(buttonWidth, buttonHeight)
	self.nopeButton:SetPos(startX + buttonWidth + spacing, buttonY)
	self.nopeButton:SetText("NO")
	self.nopeButton.textColor = Color(255, 230, 150)
	self.nopeButton.hoverColor = Color(255, 255, 255)
	self.nopeButton.Paint = function(this, w, h)
		local color = this.hovered and this.hoverColor or this.textColor
		
		-- Draw hover highlight (full semi-transparent rectangle)
		if this.hovered then
			surface.SetDrawColor(233, 184, 81, 100)
			surface.DrawRect(0, 0, w, h)
		end
		
		-- Draw text
		draw.SimpleText(this.text, "ixArialMenuButtonFont", w / 2, h / 2, 
			color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.nopeButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		self:GetParent():CloseCommunityPanel()
	end
	table.insert(self.buttons, self.nopeButton)
end

function PANEL:Paint(width, height)
	-- Background panel matching the main menu style
	surface.SetDrawColor(40, 30, 10, 220)
	surface.DrawRect(0, 0, width, height)
	
	-- Community panel is always focused when showing
	local isFocused = true
	
	-- Top yellow bar
	surface.SetDrawColor(249, 222, 98, 255)
	surface.DrawRect(0, 0, width, 12)
	
	-- Horizontal lines/strips
	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, height, 80 do
		surface.DrawRect(0, i, width, 40)
	end
	
	-- Animated scanlines that move down (golden tint)
	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(80, 60, 20, 30)
	for i = 0, height, 2 do
		surface.DrawRect(0, i + scanlineOffset, width, 1)
	end

	-- Subtle screen flicker effect (warm tint)
	local flickerIntensity = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flickerIntensity, 0, 10))
	surface.DrawRect(0, 0, width, height)

	-- Animated horizontal scan bar that moves slowly (golden glow)
	local scanBarY = (CurTime() * 50) % (height + 100) - 50
	surface.SetDrawColor(249, 222, 98, 8)
	surface.DrawRect(0, scanBarY, width, 3)

	-- Extremely subtle grain effect
	draw.NoTexture()
	for i = 1, math.floor(width * height * 0.0003) do
		local grainX = math.random(0, width)
		local grainY = math.random(0, height)
		local grainAlpha = math.random(3, 8)
		surface.SetDrawColor(255, 230, 150, grainAlpha)
		surface.DrawRect(grainX, grainY, 1, 1)
	end
	
	-- Corner frame decorations
	local cornerSize = 40
	local cornerThick = 3
	-- Community panel is always focused when showing
	surface.SetDrawColor(249, 222, 98, 255)
	
	-- Top-left corner
	surface.DrawRect(0, 0, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(0, 0, cornerThick, cornerSize) -- Vertical
	
	-- Top-right corner
	surface.DrawRect(width - cornerSize, 0, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(width - cornerThick, 0, cornerThick, cornerSize) -- Vertical
	
	-- Bottom-left corner
	surface.DrawRect(0, height - cornerThick, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(0, height - cornerSize, cornerThick, cornerSize) -- Vertical
	
	-- Bottom-right corner
	surface.DrawRect(width - cornerSize, height - cornerThick, cornerSize, cornerThick) -- Horizontal
	surface.DrawRect(width - cornerThick, height - cornerSize, cornerThick, cornerSize) -- Vertical
	
	-- Title text
	draw.SimpleText("DO YOU WANT TO OPEN THIS WEBSITE?", "ixArialMenuButtonFont", 
		width/2, 60, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- URL text
	draw.SimpleText(self.communityURL, "ixArialMenuButtonFont", 
		width/2, 110, Color(255, 255, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("ixCharMenuCommunity", PANEL, "ixCharMenuPanel")

-- credits popup panel (fullscreen with particles)
PANEL = {}

-- Configurable credits list (3 columns)
-- Order: Custom names -> Companies/Communities -> Real person names
local CREDITS_CONFIG = {
	-- Left column
	{
		-- Custom names/gamertags
		{"dayflare"},
		{"VIXXYHIXXY"},
		{"Cheeky"},
		{"LordMax"},
		{"hawke"},
		{"Creekmando"},
		{"Papabear"},
		{"Cazzete"},
		{"falco"},
		{"graves"},
		{"dj bob"},
		{"KosterZetro"},
		{"Milkyway"},
		{"Roxxie"},
		{"Guywhoisguy"},
		{"Zipy"},
		{"Alex Grist"},
		{"Igor Radovanovic"},
		{"Jaydawg"},
		{"Luna"},
		{"Black Tea"},
		{"TankNut"},
		{"wowm0d"},
		{"Bilwin"},
		{"Rain GBizzle"},
		{"Brickwall"},
		{"Vicky Frenzy"},
		{"TECHYPIG"},
		{"Daave"},
		{"Broken"},
		{"Atle"},
		{"Votton"},
		{"Legion"},
		{"Pixel"},
		{"Heat"},
		{"Charly"},
		{"Abyss"},
		{"Loxy"},
		{"Hayden"},
		{"Goose"},
		{"Lord-Rad-X"},
		{"Noodle"},
		{"M!nt"},
		{"Rabithunter"},
		{"Denuke"},
		{"Neonity"},
		{"Crab"},
		{"Aspect"},
		{"Gr4Ss"},
		{"Fruity"},
		{"Geferon"},
		{"Miliviu"},
		{"Whitehole"},
		{"Naast Kyram"},
		{"Mango"},
		{"kawasaniac"},
		{"Garry Newman"},
		{"Rubat"},
		{"CLANKERt_"},
		{"Ultrash0ck"},
		{"YuRaNnNzZZ"},
		{"DBot"},
		{"ResolutionBlue"},
		{"ShadowSorcery"},
		{"Random Dude"},
		{"jQueary"},
		{"TheDesertRoad"},
		{"Xonoxt"},
		{"Uma Fawx"},
		{"76561198195710711"},
		{"LonelyAndLookin4Fun"},
		{"desu"},
		{"StyledStrike"},
		{"Joker Gaming"},
		{"Red Fruit"},
		{"Endline Freeman"},
		{"Im Not Meow Meow"},
		{"Miyo"},
		{"Nak"},
		-- Companies/Communities
		{"Transcend Community"},
		{"Valve Corporation"},
		{"Facepunch Studios"},
		{"Crowbar Collective"},
		{"Project Synapse"},
		{"nebulous.cloud"},
		{"NutScript"},
		{"Willard Networks"},
		{"Helix Framework"},
		{"Minerva Servers"},
		{"CloudSixteen"},
		-- Real person names
		{"Gabe Newell"},
		{"Marc Laidlaw"},
		{"Robin Walker"},
		{"Erik Wolpaw"},
		{"Chet Faliszek"},
		{"John Cook"},
	},
	-- Middle column
	{
		-- Real person names continued
		{"Jay Stelly"},
		{"Kelly Bailey"},
		{"Mike Morasky"},
		{"Bill Van Buren"},
		{"Dhabih Eng"},
		{"William Moodhe"},
		{"Zak Goodwin"},
		{"Sasha Radovanovic"},
		{"Evgeny Akabenko"},
		{"Matthew An"},
		{"Lakulish Antani"},
		{"Max Aristov"},
		{"Ricardo Ariza"},
		{"Gautam Babbar"},
		{"Amy Baisch"},
		{"Dan Ballance"},
		{"Jeff Ballinger"},
		{"Ken Banks"},
		{"Aaron Barber"},
		{"Jeep Barnett"},
		{"Michael Baskett"},
		{"Jeremy Bennett"},
		{"Dan Berger"},
		{"Yahn Bernier"},
		{"Ken Birdwell"},
		{"Derrick Birum"},
		{"Mike Blumenkrantz"},
		{"Paul Boyce"},
		{"Jason Brashill"},
		{"Charlie Brown"},
		{"Charlie Burgin"},
		{"Andrew Burke"},
		{"Augusta Butlin"},
		{"John Cassells"},
		{"Dario Casali"},
		{"Chris Chin"},
		{"Jungah Choi"},
		{"Greg Coomer"},
		{"Scott Dalton"},
		{"Ariel Diaz"},
		{"Katie Engel"},
		{"Chris Erickson"},
		{"Mike Dussault"},
		{"David Feise"},
		{"Bill Fletcher"},
		{"Kathy Gehrig"},
		{"Joel Gelling"},
		{"Jamaal Bradley"},
		{"Chris Green"},
		{"Bronwen Grimes"},
		{"Aaron Halifax"},
		{"Isabelle Haig"},
		{"Jason Holtman"},
		{"Brandon Idol"},
		{"Lars Jensvold"},
		{"Emily Johnstone"},
	},
	-- Right column
	{
		-- Real person names continued
		{"Alden Kroll"},
		{"David Kircher"},
		{"Tim Larkin"},
		{"Tom Leonard"},
		{"Nick Maggiore"},
		{"Stan Melax"},
		{"Jason Mitchell"},
		{"Jane Ng"},
		{"Corey Peters"},
		{"Bay Raitt"},
		{"Tristan Reidford"},
		{"Elan Ruskin"},
		{"Jason Ruymen"},
		{"David Sawyer"},
		{"Matt Scott"},
		{"David Speyrer"},
		{"Doug Valente"},
		{"Alex Vlachos"},
		{"Danika Wright"},
		{"Kerry Davis"},
		{"Tejeev Kohli"},
		{"Greg Goodrich"},
		{"Andrea Wicklund"},
		{"Kimberly Woosley"},
		{"Leslie Leland"},
		{"Phil Co"},
		{"Moby Francke"},
		{"Randy Lundeen"},
		{"Scott Lynch"},
		{"Sam Kalman"},
		{"Jake Rodkin"},
		{"Torsten Zabka"},
		{"Ido Magal"},
		{"Chris Douglass"},
		{"Sean Vanaman"},
		{"Chris Remo"},
		{"Olly Moss"},
		{"Matt Wilde"},
		{"Joshua Weier"},
		{"Realm Lovejoy"},
		{"Steve Bond"},
		{"Chris Carollo"},
		{"Lauren Scott"},
		{"Laura Dubuk"},
		{"Quintin Dorje"},
		{"Emily Hoffman"},
		{"Brett Douville"},
		{"Mike Ambinder"},
		{"Doug Church"},
		{"Scott Klintworth"},
		{"Riggs"},
		{"Kumazaki"},
	}
}

function PANEL:Init()
	self:SetSize(ScrW(), ScrH())
	self:SetPos(0, 0)
	
	-- Load background image (same as transcend intro)
	self.backgroundMat = Material("transcend/transcend-intro.png", "smooth")
	
	-- Load particle sprite
	self.particleSprite = Material("particle/particle_smokegrenade")
	
	-- Initialize particles (same as transcend intro)
	self.particles = {}
	for i = 1, 25 do
		local startAlpha = (i <= 12) and math.random(50, 90) or 0 -- Subtle dust visibility
		table.insert(self.particles, {
			x = math.random(0, ScrW()),
			y = math.random(0, ScrH()),
			vx = math.Rand(-15, 15),
			vy = math.Rand(-15, 15),
			size = math.random(12, 24),
			alpha = startAlpha,
			targetAlpha = math.random(50, 90), -- Subtle dust visibility
			fadeState = (startAlpha > 0) and "hold" or "in",
			fadeTimer = 0,
			fadeInDuration = math.Rand(1.5, 3),
			holdDuration = math.Rand(3, 6),
			fadeOutDuration = math.Rand(1.5, 3)
		})
	end
	
	-- Initialize credit rectangles with staggered animation and paging
	self.creditItems = {}
	self.pages = {} -- Store pages of credit items
	local columnWidth = 350 -- Fixed column width
	local totalWidth = columnWidth * 3
	local startX = (ScrW() - totalWidth) / 2 -- Center all columns
	local startY = 120 -- Start from top
	local itemHeight = 28 -- Height of each rectangle
	local nameSpacing = 38 -- Spacing between rectangles (includes gap)
	local fixedRectWidth = 300 -- All rectangles will be this width
	
	-- Calculate max items per page per column
	local availableHeight = ScrH() - 250 -- Leave space for top/bottom margins and logo
	local maxItemsPerColumn = math.floor(availableHeight / nameSpacing)
	
	-- Pre-calculate text widths so rectangles know how wide to be
	surface.SetFont("ixCreditsFont")
	
	-- Build pages by distributing names across columns
	-- Collect all names in order (custom -> companies -> real names)
	local allNames = {}
	for col = 1, 3 do
		for row = 1, #CREDITS_CONFIG[col] do
			table.insert(allNames, CREDITS_CONFIG[col][row][1])
		end
	end
	
	-- Calculate names per page (fill all 3 columns)
	local maxNamesPerPage = maxItemsPerColumn * 3
	
	-- Split into pages with even name counts on every page.
	-- Calculate total pages first, then distribute names evenly.
	local totalPages = math.ceil(#allNames / maxNamesPerPage)
	local namesPerPage = math.ceil(#allNames / totalPages)
	-- Ensure names per page is even
	if namesPerPage % 2 ~= 0 then
		namesPerPage = namesPerPage + 1
	end

	local nameIndex = 1
	for pageIndex = 1, totalPages do
		local currentPage = {}
		local remaining = #allNames - nameIndex + 1
		local itemsThisPage = math.min(namesPerPage, remaining)

		-- Distribute across 3 columns as evenly as possible
		local basePerColumn = math.floor(itemsThisPage / 3)
		local remainder = itemsThisPage % 3
		local countsPerColumn = {
			basePerColumn + (remainder >= 1 and 1 or 0),
			basePerColumn + (remainder >= 2 and 1 or 0),
			basePerColumn
		}
		
		-- Fill 3 columns for this page
		for col = 1, 3 do
			local columnCenterX = startX + (col - 1) * columnWidth + (columnWidth / 2)
			
			-- Fill this column with its balanced count
			for row = 0, countsPerColumn[col] - 1 do
				if nameIndex <= #allNames then
					local name = allNames[nameIndex]
					local currentY = startY + row * nameSpacing
					
					-- Get text dimensions
					local textWidth, textHeight = surface.GetTextSize(name)
					
					-- Calculate initial delay based on position (staggered wave effect)
					local delay = (col - 1) * 0.2 + row * 0.15
					
					table.insert(currentPage, {
						name = name,
						x = columnCenterX,
						y = currentY,
						textWidth = textWidth,
						textHeight = textHeight,
						rectWidth = fixedRectWidth,
						height = itemHeight,
						progress = 0,
						delay = delay,
						animDuration = 1.2,
					})
					
					nameIndex = nameIndex + 1
				else
					break
				end
			end
		end
		
		if #currentPage > 0 then
			table.insert(self.pages, currentPage)
		end
	end
	
	-- Page management
	self.currentPageIndex = 1
	self.creditItems = self.pages[1] or {}
	self.pageState = "fadingIn" -- States: fadingIn, showing, fadingOut, transitioning
	self.pageTimer = 0
	
	-- Credits timeline target: all columns appear/disappear within 2:37 (157 seconds).
	local totalPages = #self.pages
	local targetEndTime = 144
	local firstPageDelay = 17
	local panelFadeDuration = 5

	-- Compute fixed time from each page's actual max delay so the total timing stays accurate.
	local totalFixedTime = 0
	for pageIndex, page in ipairs(self.pages) do
		local pageMaxDelay = 0

		for _, item in ipairs(page) do
			pageMaxDelay = math.max(pageMaxDelay, item.delay or 0)
		end

		local pageAnimationTime = pageMaxDelay + 1.2
		local pageFixed = panelFadeDuration + pageAnimationTime + panelFadeDuration

		if pageIndex == 1 then
			pageFixed = pageFixed + firstPageDelay
		end

		totalFixedTime = totalFixedTime + pageFixed
	end
	
	-- Calculate display time
	local totalDisplayTime = targetEndTime - totalFixedTime
	self.pageShowDuration = math.max(0.5, totalDisplayTime / totalPages)
	self.pageSoundPlayed = false
	
	-- Calculate actual end time
	local calculatedEndTime = totalFixedTime + (self.pageShowDuration * totalPages)
	
	print(string.format("Credits timing: %d pages, %d items per column", totalPages, maxItemsPerColumn))
	print(string.format("  Fixed time: %.1fs", totalFixedTime))
	print(string.format("  Display time: %.2fs per page x %d pages = %.1fs", self.pageShowDuration, totalPages, self.pageShowDuration * totalPages))
	print(string.format("  TOTAL: %.1fs (target 157.0s)", calculatedEndTime))
	
	-- Play credits music
	sound.PlayFile("sound/ixhlarp/hla-credits.mp3", "noplay", function(channel, errCode, errStr)
		if (!IsValid(channel)) then return end

		-- If the credits panel was closed while this load was in flight, don't
		-- start an orphaned track on top of the menu music.
		if (!IsValid(self) or self.bRemoved) then
			channel:Stop()
			return
		end

		self.creditsMusic = channel
		channel:Play()
		channel:SetVolume(0.7)
	end)
	
	-- Final title image timing (after all pages complete)
	self.titleImage = Material("transcend/transcend-title.png", "smooth")
	self.titleImageState = "waiting" -- States: waiting, delay, fadingIn, holding, fadingOut, waitAudio, complete
	self.titleImageAlpha = 0
	self.titleImageWidth = 1152
	self.titleImageHeight = 211
	
	-- Timing for title image (11 seconds total after columns disappear)
	self.titleDelayDuration = 0 -- Start immediately after last columns fade out
	self.titleFadeInDuration = 4
	self.titleHoldDuration = 9
	self.titleFadeOutDuration = 4
	-- Total: 0 + 4 + 12 + 4 = 20 seconds
	
	-- Overall fade-in for entire panel
	self.panelFadeStart = CurTime() + firstPageDelay -- Wait before first page fade in
	self.panelFadeDuration = panelFadeDuration -- 5 seconds to fade in/out
	self.panelAlpha = 0
	self.fadeComplete = false
end

function PANEL:Think()
	-- Check for ESC key press (backup method)
	if input.IsKeyDown(KEY_ESCAPE) then
		if not self.escPressed then
			self.escPressed = true
			if IsValid(self.parentMenu) then
				self.parentMenu:CloseCreditsPanel()
			else
				self:Remove()
			end
		end
	else
		self.escPressed = false
	end
	
	-- Update page system
	local currentTime = CurTime()
	
	if self.pageState == "fadingIn" then
		-- Fade in current page (wait until fade start time)
		if currentTime >= self.panelFadeStart and self.panelAlpha < 255 then
			local elapsed = currentTime - self.panelFadeStart
			local progress = math.Clamp(elapsed / self.panelFadeDuration, 0, 1)
			
			-- Ease in for smooth fade
			progress = progress * progress
			
			self.panelAlpha = math.floor(progress * 255)
			
			if self.panelAlpha >= 255 then
				self.fadeComplete = true
				self.pageState = "showing"
				-- Play sound effect once when animations start
				if not self.pageSoundPlayed then
					surface.PlaySound("ixhlarp/hla-credits-sfx.mp3")
					self.pageSoundPlayed = true
				end
				-- Set animation start times for credit items NOW
				for _, item in ipairs(self.creditItems) do
					item.startTime = currentTime + item.delay
				end
			end
		end
	elseif self.pageState == "showing" then
		-- Update credit item animations
		local allComplete = true
		for _, item in ipairs(self.creditItems) do
			if item.startTime and currentTime >= item.startTime and item.progress < 1 then
				local elapsed = currentTime - item.startTime
				item.progress = math.Clamp(elapsed / item.animDuration, 0, 1)
				
				-- Ease out cubic for smooth animation
				item.progress = 1 - math.pow(1 - item.progress, 3)
				
				if item.progress < 1 then
					allComplete = false
				end
			elseif not item.startTime or item.progress < 1 then
				allComplete = false
			end
		end
		
		-- If all animations complete, start timer before fade out
		if allComplete and self.fadeComplete then
			if not self.pageCompleteTime then
				self.pageCompleteTime = currentTime
			elseif currentTime - self.pageCompleteTime >= self.pageShowDuration then
				-- Time to fade out and move to next page
				if self.currentPageIndex < #self.pages then
					self.pageState = "fadingOut"
					self.fadeOutStart = currentTime
				else
					-- All pages done, start title image sequence
					self.pageState = "fadingOut"
					self.fadeOutStart = currentTime
				end
			end
		end
	elseif self.pageState == "fadingOut" then
		-- Fade out current page
		local elapsed = currentTime - self.fadeOutStart
		local progress = math.Clamp(elapsed / self.panelFadeDuration, 0, 1)
		
		-- Ease out for smooth fade
		progress = progress * progress
		
		self.panelAlpha = math.floor(255 * (1 - progress))
		
		if self.panelAlpha <= 0 then
			-- Check if there are more pages
			if self.currentPageIndex < #self.pages then
				-- Move to next page
				self.currentPageIndex = self.currentPageIndex + 1
				self.creditItems = self.pages[self.currentPageIndex] or {}
				
				-- Reset for new page
				for _, item in ipairs(self.creditItems) do
					item.progress = 0
					item.startTime = nil
				end
				
				self.pageState = "fadingIn"
				self.panelFadeStart = currentTime -- No delay for subsequent pages
				-- Keep fade duration at 5 seconds for consistency
				self.fadeComplete = false
				self.pageCompleteTime = nil
				self.pageSoundPlayed = false -- Reset sound flag for new page
			else
				-- All pages done, start title image sequence
				self.pageState = "complete"
				self.titleImageState = "delay"
				self.titleDelayStart = currentTime
			end
		end
	end
	
	-- Update title image sequence (after all pages complete)
	if self.pageState == "complete" then
		if self.titleImageState == "delay" then
			-- Start immediately after the last page fades out
			local elapsed = currentTime - self.titleDelayStart
			if elapsed >= self.titleDelayDuration then
				self.titleImageState = "fadingIn"
				self.titleFadeInStart = currentTime
			end
		elseif self.titleImageState == "fadingIn" then
			-- Fade in over 3 seconds
			local elapsed = currentTime - self.titleFadeInStart
			local progress = math.Clamp(elapsed / self.titleFadeInDuration, 0, 1)
			
			-- Ease in for smooth fade
			progress = progress * progress
			
			self.titleImageAlpha = math.floor(progress * 255)
			
			if self.titleImageAlpha >= 255 then
				self.titleImageState = "holding"
				self.titleHoldStart = currentTime
			end
		elseif self.titleImageState == "holding" then
			-- Hold for 5 seconds
			local elapsed = currentTime - self.titleHoldStart
			if elapsed >= self.titleHoldDuration then
				self.titleImageState = "fadingOut"
				self.titleFadeOutStart = currentTime
			end
		elseif self.titleImageState == "fadingOut" then
			-- Fade out over 3 seconds
			local elapsed = currentTime - self.titleFadeOutStart
			local progress = math.Clamp(elapsed / self.titleFadeOutDuration, 0, 1)
			
			-- Ease out for smooth fade
			progress = progress * progress
			
			self.titleImageAlpha = math.floor(255 * (1 - progress))
			
			if self.titleImageAlpha <= 0 then
				-- Keep the panel open until credits music fully finishes.
				self.titleImageState = "waitAudio"
			end
		elseif self.titleImageState == "waitAudio" then
			local channel = self.creditsMusic
			local stoppedState = GMOD_CHANNEL_STOPPED or 0

			if not channel or channel:GetState() == stoppedState then
				self.titleImageState = "complete"
				if IsValid(self.parentMenu) then
					self.parentMenu:CloseCreditsPanel()
				else
					self:Remove()
				end
			end
		end
	end
	
	-- Update particles (same logic as transcend intro)
	for _, particle in ipairs(self.particles) do
		-- Update position with slow movement
		particle.x = particle.x + particle.vx * FrameTime()
		particle.y = particle.y + particle.vy * FrameTime()
		
		-- Wrap around screen edges
		if particle.x < -50 then
			particle.x = ScrW() + 50
		elseif particle.x > ScrW() + 50 then
			particle.x = -50
		end
		
		if particle.y < -50 then
			particle.y = ScrH() + 50
		elseif particle.y > ScrH() + 50 then
			particle.y = -50
		end
		
		-- Update fade state
		particle.fadeTimer = particle.fadeTimer + FrameTime()
		
		if particle.fadeState == "in" then
			particle.alpha = math.Approach(particle.alpha, particle.targetAlpha, FrameTime() * (particle.targetAlpha / particle.fadeInDuration))
			
			if particle.fadeTimer >= particle.fadeInDuration then
				particle.fadeState = "hold"
				particle.fadeTimer = 0
			end
		elseif particle.fadeState == "hold" then
			particle.alpha = particle.targetAlpha
			
			if particle.fadeTimer >= particle.holdDuration then
				particle.fadeState = "out"
				particle.fadeTimer = 0
			end
		elseif particle.fadeState == "out" then
			particle.alpha = math.Approach(particle.alpha, 0, FrameTime() * (particle.targetAlpha / particle.fadeOutDuration))
			
			if particle.fadeTimer >= particle.fadeOutDuration then
				-- Reset particle at new random position
				particle.x = math.random(0, ScrW())
				particle.y = math.random(0, ScrH())
				particle.vx = math.Rand(-15, 15)
				particle.vy = math.Rand(-15, 15)
				particle.targetAlpha = math.random(50, 90)
				particle.fadeState = "in"
				particle.fadeTimer = 0
				particle.fadeInDuration = math.Rand(1.5, 3)
				particle.holdDuration = math.Rand(3, 6)
				particle.fadeOutDuration = math.Rand(1.5, 3)
			end
		end
	end
end

function PANEL:OnKeyCodePressed(keyCode)
	-- Close on ESC key
	if keyCode == KEY_ESCAPE then
		if IsValid(self.parentMenu) then
			self.parentMenu:CloseCreditsPanel()
		else
			self:Remove()
		end
		
		gui.HideGameUI()
		return true
	end
	
	return false
end

function PANEL:OnRemove()
	self.bRemoved = true

	-- Stop credits music
	if (IsValid(self.creditsMusic)) then
		self.creditsMusic:Stop()
		self.creditsMusic = nil
	end

	-- Make sure to restore game UI when removed
	gui.HideGameUI()
end

function PANEL:Paint(width, height)
	-- Draw background image (same as transcend intro)
	if self.backgroundMat and not self.backgroundMat:IsError() then
		surface.SetDrawColor(255, 255, 255, 255)
		surface.SetMaterial(self.backgroundMat)
		surface.DrawTexturedRect(0, 0, width, height)
	else
		-- Fallback to white background
		surface.SetDrawColor(255, 255, 255, 255)
		surface.DrawRect(0, 0, width, height)
	end
	
	-- Draw floating dust particles (same as transcend intro)
	surface.SetMaterial(self.particleSprite)
	for _, particle in ipairs(self.particles) do
		-- Black particles
		surface.SetDrawColor(0, 0, 0, particle.alpha)
		surface.DrawTexturedRect(particle.x - particle.size / 2, particle.y - particle.size / 2, particle.size, particle.size)
	end
	
	-- Draw credit items with Valve-style animated rectangles
	draw.NoTexture()
	surface.SetFont("ixCreditsFont")
	
	-- Apply overall panel fade
	if self.panelAlpha > 0 then
		for _, item in ipairs(self.creditItems) do
			-- Draw name text (after fade-in is complete, with fade alpha)
			if self.fadeComplete then
				local nameColor = Color(60, 60, 60, self.panelAlpha)
				draw.SimpleText(item.name, "ixCreditsFont", 
					item.x, item.y + 2, nameColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			end
			
			-- Draw ONE solid rectangle covering the entire name
			local rectColor = Color(70, 70, 70, self.panelAlpha) -- Dark gray rectangle with fade
			
			-- Use fixed width for all rectangles
			local fullWidth = item.rectWidth
			local rectHeight = item.height -- Use fixed height for consistent rectangle size
			
			-- Calculate rectangle X position (centered on text)
			local rectX = item.x - (fullWidth / 2)
			
			local currentWidth = fullWidth
			local xOffset = 0
			
			-- Only animate rectangle AFTER fade-in is complete
			if self.fadeComplete then
				-- Simple animation: width decreases from full to 0
				currentWidth = fullWidth * (1 - item.progress)
				-- Move X position to the right as width decreases (shrink from left to right)
				xOffset = fullWidth * item.progress
			end
			
			if currentWidth > 1 then
				surface.SetDrawColor(rectColor)
				-- Draw single rectangle, shrinking from left edge (moves right as it shrinks)
				surface.DrawRect(rectX + xOffset, item.y, currentWidth, rectHeight)
			end
		end
	end
	
	-- Draw final title image (after all credits) - colored black
	if self.titleImageAlpha > 0 and self.titleImageState ~= "waiting" then
		if self.titleImage and not self.titleImage:IsError() then
			-- Center the image on screen
			local imgX = (width - self.titleImageWidth) / 2
			local imgY = (height - self.titleImageHeight) / 2
			
			surface.SetDrawColor(0, 0, 0, self.titleImageAlpha)
			surface.SetMaterial(self.titleImage)
			surface.DrawTexturedRect(imgX, imgY, self.titleImageWidth, self.titleImageHeight)
		end
	end
	
	-- Draw "HELIX" logo at bottom center (visible during credits, hidden during title)
	if self.panelAlpha > 0 and self.titleImageState == "waiting" then
		local logoY = height - 80
		local logoText = "HELIX"
		local logoColor = Color(60, 60, 60, self.panelAlpha)
		
		-- Draw logo box (smaller, between ESC text and names)
		surface.SetFont("ixCreditsFont")
		local logoWidth, logoHeight = surface.GetTextSize(logoText)
		local logoPadding = 12
		local boxX = (width - logoWidth - logoPadding * 2) / 2
		local boxY = logoY - logoPadding / 2
		
		-- Draw box border
		surface.SetDrawColor(logoColor)
		surface.DrawOutlinedRect(boxX, boxY, logoWidth + logoPadding * 2, logoHeight + logoPadding, 2)
		
		-- Draw logo text
		draw.SimpleText(logoText, "ixCreditsFont", 
			width/2, logoY, logoColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
	end
	
end

vgui.Register("ixCharMenuCredits", PANEL, "EditablePanel")

-- container panel
PANEL = {}

function PANEL:Init()
	if (IsValid(ix.gui.loading)) then
		ix.gui.loading:Remove()
	end

	if (IsValid(ix.gui.characterMenu)) then
		if (IsValid(ix.gui.characterMenu.channel)) then
			ix.gui.characterMenu.channel:Stop()
		end
		ix.gui.characterMenu:Remove()
	end

	self:SetSize(ScrW(), ScrH())
	self:SetPos(0, 0)

	-- main menu panel
	self.mainPanel = self:Add("ixCharMenuMain")
	self.mainPanel:SetSize(600, 450)
	self.mainPanel:SetPaintedManually(true)

	-- community panel
	self.communityPanel = self:Add("ixCharMenuCommunity")
	self.communityPanel:SetSize(600, 300)
	self.communityPanel:SetPaintedManually(true)

	-- character creation panel (3D2D style)
	self.newCharacterPanel = self:Add("ixCharMenuNew")
	self.newCharacterPanel:SetSize(600, 570)
	self.newCharacterPanel:SetPaintedManually(true)
	
	-- load character panel (3D2D style)
	self.loadCharacterPanel = self:Add("ixCharLoad3D2D")
	self.loadCharacterPanel:SetSize(800, 600)
	self.loadCharacterPanel:SetPaintedManually(true)

	self.notice = self:Add("ixNoticeBar")

	self:MakePopup()

	self.currentAlpha = 255
	self.volume = 0
	self.showingCommunityPanel = false
	self.showingCharCreatePanel = false
	self.showingCharLoadPanel = false
	self.cursorAlpha = 30 -- Start with low alpha
	self.targetCursorAlpha = 30
	self.lastHoveredButton = nil -- Track last hovered button for sound
	self.customCursorEnabled = false -- Track if custom cursor is enabled
	ix.gui.characterMenu = self

	-- Play music only if intro is complete
	-- Don't play if introComplete is explicitly false (meaning intro is about to show/showing)
	if (ix.introComplete == true) then
		self:PlayMusic()
	elseif (ix.introComplete == nil and !IsValid(ix.gui.intro)) then
		-- Only play if intro system was never initialized
		self:PlayMusic()
	end
	
	-- Only enable custom cursor if intro is not active
	if (!ix.introActive) then
		self:EnableCustomCursor()
	end
	
	-- Ensure mapscene gets initialized
	local mapscene = ix.plugin.Get("mapscene")
	if mapscene then
		mapscene.index = nil
		mapscene.startTime = nil
	end
	
	-- Play menu open sound only when intro has already completed (e.g. reopening
	-- the menu via the logout button). During initial load, ix.introComplete is
	-- false and the intro panel's OnRemove plays this sound once the intro
	-- finishes -- so we must NOT play it here, otherwise it doubles.
	if (ix.introComplete == true) then
		surface.PlaySound("ui/hls_ui_appear.wav")
	end
	
	hook.Run("OnCharacterMenuCreated", self)
end

function PANEL:EnableCustomCursor()
	if (self.customCursorEnabled) then
		return -- Already enabled
	end
	
	self.customCursorEnabled = true
	
	-- Completely hide the real mouse cursor - only show our custom 3D2D cursor
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	gui.EnableScreenClicker(true)
	
	-- Add multiple hooks to aggressively hide cursor
	hook.Add("Think", "ixCharMenu_HideCursor", function()
		if IsValid(ix.gui.characterMenu) and !ix.gui.characterMenu:IsClosing() and ix.gui.characterMenu.customCursorEnabled then
			vgui.GetWorldPanel():SetCursor("blank")
			gui.EnableScreenClicker(true)
			
			-- Additional cursor hiding methods
			local pnl = vgui.GetHoveredPanel()
			if IsValid(pnl) then
				pnl:SetCursor("blank")
			end
		else
			hook.Remove("Think", "ixCharMenu_HideCursor")
		end
	end)
	
	hook.Add("PostRenderVGUI", "ixCharMenu_HideCursor", function()
		if IsValid(ix.gui.characterMenu) and !ix.gui.characterMenu:IsClosing() and ix.gui.characterMenu.customCursorEnabled then
			vgui.GetWorldPanel():SetCursor("blank")
		else
			hook.Remove("PostRenderVGUI", "ixCharMenu_HideCursor")
		end
	end)
end

function PANEL:PlayMusic()
	-- Stop any currently playing menu music and clear the reference so an
	-- in-flight async load from a previous call cannot resurrect it. This is
	-- what previously caused the menu track to double up and phase/cut out.
	if (IsValid(self.channel)) then
		self.channel:Stop()
		self.channel = nil
	end

	-- Generation token: only the most recent PlayMusic call is allowed to keep
	-- its channel. Any stale callback (from a superseded, faster call) stops its
	-- own channel instead of orphaning it on top of the new one.
	self.musicLoadId = (self.musicLoadId or 0) + 1
	local loadId = self.musicLoadId

	local path = "sound/" .. ix.config.Get("music")
	local url = path:match("http[s]?://.+")
	local play = url and sound.PlayURL or sound.PlayFile
	path = url and url or path

	play(path, "noplay", function(channel, error, message)
		if (!IsValid(channel)) then
			return
		end

		-- Reject stale loads: the menu was removed or a newer PlayMusic call
		-- superseded this one. Stop this channel so it cannot play orphaned.
		if (!IsValid(self) or loadId ~= self.musicLoadId) then
			channel:Stop()
			return
		end

		channel:SetVolume(self.volume or 0)
		channel:EnableLooping(true)
		channel:Play()

		self.channel = channel

		self:CreateAnimation(1, {
			index = 10,
			target = {volume = 1},

			Think = function(animation, panel)
				if (IsValid(panel.channel)) then
					panel.channel:SetVolume(self.volume * 0.5)
				end
			end
		})
	end)
end

function PANEL:OnClose()
end

function PANEL:IsClosing()
	return self.bClosing
end

function PANEL:Close()
	self.bClosing = true
	
	-- Remove all cursor hiding hooks
	hook.Remove("Think", "ixCharMenu_HideCursor")
	hook.Remove("PostRenderVGUI", "ixCharMenu_HideCursor")
	
	-- Restore normal cursor when closing
	self:SetCursor("arrow")
	vgui.GetWorldPanel():SetCursor("arrow")
	
	gui.EnableScreenClicker(false)
	self:Remove()
end

function PANEL:Paint(width, height)
	-- We don't want standard 2D painting for the main menu if it's 3D2D
	-- But we keep this for subpanels if needed
	
	-- Ensure cursor stays hidden
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
end

function PANEL:GetLookPos(panel, offsetX)
	offsetX = offsetX or 0
	
	-- Get mouse position relative to screen center
	local mx, my = gui.MousePos()
	local scrW, scrH = ScrW(), ScrH()
	local centerX, centerY = scrW / 2, scrH / 2
	
	-- Calculate offset from center
	local mouseOffsetX = mx - centerX
	local mouseOffsetY = my - centerY
	
	-- Get panel dimensions
	local panelWidth, panelHeight = panel:GetSize()
	
	-- Map screen space to panel space with sensitivity
	local sensitivity = 0.8
	local x = (panelWidth / 2) + ((mouseOffsetX - offsetX) * sensitivity)
	local y = (panelHeight / 2) + (mouseOffsetY * sensitivity)
	
	-- Check if within panel bounds
	if x >= 0 and x <= panelWidth and y >= 0 and y <= panelHeight then
		return x, y, true
	end
	
	return x, y, false
end

function PANEL:Think()
	-- Don't process cursor or interactions during intro
	if (!self.customCursorEnabled) then
		return
	end
	
	-- ALWAYS enforce hidden cursor every frame
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	gui.EnableScreenClicker(true)
	
	-- Hide cursor on any hovered panel
	local hoveredPanel = vgui.GetHoveredPanel()
	if IsValid(hoveredPanel) then
		hoveredPanel:SetCursor("blank")
	end
	
	local isHoveringButton = false
	
	-- Enforce hidden cursor when character create or load menu is open
	if self.showingCharCreatePanel or self.showingCharLoadPanel then
		self:SetCursor("blank")
		vgui.GetWorldPanel():SetCursor("blank")
		gui.EnableScreenClicker(true)
		
		-- Force hide cursor on all child panels
		if self.showingCharCreatePanel and IsValid(self.newCharacterPanel) then
			self.newCharacterPanel:SetCursor("blank")
			for _, child in ipairs(self.newCharacterPanel:GetChildren()) do
				if IsValid(child) then
					child:SetCursor("blank")
				end
			end
		end
		
		if self.showingCharLoadPanel and IsValid(self.loadCharacterPanel) then
			self.loadCharacterPanel:SetCursor("blank")
			for _, child in ipairs(self.loadCharacterPanel:GetChildren()) do
				if IsValid(child) then
					child:SetCursor("blank")
				end
			end
		end
	end
	
	-- Handle character load panel if visible
	if self.showingCharLoadPanel and IsValid(self.loadCharacterPanel) and self.loadCharacterPanel:IsShowing() then
		local loadOffsetX = 650 -- Offset from main menu
		local x, y, hit = self:GetLookPos(self.loadCharacterPanel, loadOffsetX)
		
		-- If confirmation dialog is showing, prioritize it
		if IsValid(self.loadCharacterPanel.confirmDialog) and self.loadCharacterPanel.confirmDialog:IsShowing() then
			-- Update hover for confirmation dialog
			self.loadCharacterPanel.confirmDialog:UpdateHover(x, y)
			
			-- Handle click on confirmation dialog
			if input.IsMouseDown(MOUSE_LEFT) and !self.clickHandled then
				self.clickHandled = true
				self.loadCharacterPanel.confirmDialog:HandleClick(x, y)
			end
			
			-- Set cursor to show we're hovering the dialog
			isHoveringButton = true
		elseif hit then
			-- Check hover for character list buttons
			for _, btn in ipairs(self.loadCharacterPanel.characterButtons) do
				if IsValid(btn) then
					local bx, by = btn:GetPos()
					local bw, bh = btn:GetSize()
					
					-- Calculate the absolute position of the button in panel space
					-- characterList is at (10, 10), characterScroll is at (10, 75) inside it
					local scrollX = self.loadCharacterPanel.characterList:GetX() + self.loadCharacterPanel.characterScroll:GetX()
					local scrollY = self.loadCharacterPanel.characterList:GetY() + self.loadCharacterPanel.characterScroll:GetY()
					
					-- Get scroll offset
					local scrollOffset = self.loadCharacterPanel.characterScroll:GetVBar():GetScroll()
					
					-- Calculate button position in panel coordinates
					local btnAbsX = scrollX + bx
					local btnAbsY = scrollY + by - scrollOffset
					
					local inBounds = x >= btnAbsX and x <= (btnAbsX + bw) and y >= btnAbsY and y <= (btnAbsY + bh)
					
					-- Play hover sound when starting to hover a new button
					if inBounds and self.lastHoveredButton != btn then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredButton = btn
					end
					
					btn:SetHovered(inBounds)
					
					if inBounds then
						isHoveringButton = true
					end
					
					-- Handle click on character button
					if inBounds and input.IsMouseDown(MOUSE_LEFT) and !self.clickHandled then
						self.clickHandled = true
						if btn.DoClick then
							btn:DoClick()
						end
					end
				end
			end
			
			-- Check hover for action buttons (back, continue, delete)
			for _, btn in ipairs(self.loadCharacterPanel.buttons) do
				if IsValid(btn) and btn:IsVisible() then
					local bx, by = btn:GetPos()
					local bw, bh = btn:GetSize()
					
					local inBounds = x >= bx and x <= (bx + bw) and y >= by and y <= (by + bh)
					
					-- Play hover sound when starting to hover a new button
					if inBounds and self.lastHoveredButton != btn then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredButton = btn
					end
					
					btn:SetHovered(inBounds)
					
					if inBounds then
						isHoveringButton = true
					end
					
					-- Handle click
					if inBounds and input.IsMouseDown(MOUSE_LEFT) and !self.clickHandled then
						self.clickHandled = true
						if btn.DoClick then
							btn:DoClick()
						end
					end
				end
			end
		else
			-- Not looking at panel, unhover all
			for _, btn in ipairs(self.loadCharacterPanel.characterButtons) do
				if IsValid(btn) then
					btn:SetHovered(false)
				end
			end
			for _, btn in ipairs(self.loadCharacterPanel.buttons) do
				if IsValid(btn) and btn:IsVisible() then
					btn:SetHovered(false)
				end
			end
			if self.lastHoveredButton != nil then
				self.lastHoveredButton = nil
			end
		end
		
		-- Make sure main menu buttons are not hovered when char load is open
		if IsValid(self.mainPanel) and self.mainPanel.buttons then
			for _, btn in ipairs(self.mainPanel.buttons) do
				if IsValid(btn) then
					btn:SetHovered(false)
				end
			end
		end
	-- Handle string request panel if visible - HIGHEST PRIORITY
	elseif self.showingCharCreatePanel and IsValid(self.newCharacterPanel) and self.newCharacterPanel.showingStringRequest then
		local charCreateOffsetX = 650 -- Offset from main menu
		local x, y, hit = self:GetLookPos(self.newCharacterPanel, charCreateOffsetX)
		
		if IsValid(self.newCharacterPanel.stringRequestPanel) then
			-- Update hover for string request
			self.newCharacterPanel.stringRequestPanel:UpdateHover(x, y)
			
			-- Handle click on string request
			if input.IsMouseDown(MOUSE_LEFT) and !self.clickHandled then
				self.clickHandled = true
				self.newCharacterPanel.stringRequestPanel:HandleClick(x, y)
			end
		end
		
		-- Don't draw custom cursor when string request is active - handled in PaintOver
		
	-- Handle character creation panel if visible - ONLY interact with char create panel
	elseif self.showingCharCreatePanel and IsValid(self.newCharacterPanel) and self.newCharacterPanel:IsShowing() then
		local charCreateOffsetX = 650 -- Offset from main menu
		local x, y, hit = self:GetLookPos(self.newCharacterPanel, charCreateOffsetX)
		
		if hit then
			isHoveringButton = self.newCharacterPanel:UpdateHover(x, y)
			
			-- Handle click on character creation panel
			if input.IsMouseDown(MOUSE_LEFT) and !self.clickHandled then
				self.clickHandled = true
				self.newCharacterPanel:HandleClick(x, y)
			end
		end
		
		-- Make sure main menu buttons are not hovered when char create is open
		if IsValid(self.mainPanel) and self.mainPanel.buttons then
			for _, btn in ipairs(self.mainPanel.buttons) do
				if IsValid(btn) then
					btn:SetHovered(false)
				end
			end
		end
	-- Handle community panel or main panel only
	else
		local x, y, hit = self:GetLookPos(self.mainPanel, 0)
		
		-- Determine which buttons to check based on active view
		local buttonsToCheck = {}
		if self.showingCommunityPanel and IsValid(self.communityPanel) then
			buttonsToCheck = self.communityPanel.buttons or {}
		elseif IsValid(self.mainPanel) then
			buttonsToCheck = self.mainPanel.buttons or {}
		end
		
		if hit then
			-- Check which button we're hovering over
			for _, btn in ipairs(buttonsToCheck) do
				if IsValid(btn) and btn:IsVisible() then
					local bx, by = btn:LocalToScreen(0, 0)
					local bw, bh = btn:GetSize()
					
					local inBounds = x >= bx and x <= (bx + bw) and y >= by and y <= (by + bh)
					
					-- Play hover sound when starting to hover a new button
					if inBounds and self.lastHoveredButton != btn then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredButton = btn
					end
					
					btn:SetHovered(inBounds)
					
					if inBounds then
						isHoveringButton = true
					end
					
					-- Handle click
					if inBounds and input.IsMouseDown(MOUSE_LEFT) then
						if !self.clickHandled then
							self.clickHandled = true
							
							-- Don't play sound here - let DoClick handle it to avoid duplicates
							
							if btn.DoClick then
								btn:DoClick()
							end
						end
					end
				end
			end
		else
			-- Not looking at panel, unhover all
			for _, btn in ipairs(buttonsToCheck) do
				if IsValid(btn) and btn:IsVisible() then
					btn:SetHovered(false)
				end
			end
			if self.lastHoveredButton != nil then
				self.lastHoveredButton = nil
			end
		end
	end
	
	-- Smooth cursor alpha transition
	self.targetCursorAlpha = isHoveringButton and 150 or 30
	self.cursorAlpha = Lerp(FrameTime() * 10, self.cursorAlpha, self.targetCursorAlpha)
	
	if !input.IsMouseDown(MOUSE_LEFT) then
		self.clickHandled = false
	end
end

function PANEL:PaintOver(width, height)
	-- Don't draw anything during intro
	if (!self.customCursorEnabled) then
		return
	end
	
	-- Fixed UI position and angle
	local uiPos = Vector(5145.236328, 9503.952148, 2737.831543)
	local uiAng = Angle(0, -135, 90)  -- Simple fixed angle: pitch, yaw, roll

	-- Draw the 3D2D UI
	cam.Start3D()
		cam.Start3D2D(uiPos, uiAng, 0.05)
			if self.showingCommunityPanel then
				-- Draw community panel
				self.communityPanel:SetPos(0, 75)  -- Centered vertically
				self.communityPanel:PaintManual()
				
				-- Draw cursor ONLY within panel bounds
				local x, y, hit = self:GetLookPos(self.mainPanel, 0)
				if hit then
					local cursorSize = 12
					local segments = 32
					
					surface.SetDrawColor(255, 255, 255, self.cursorAlpha)
					draw.NoTexture()
					local circle = {}
					for i = 0, segments do
						local angle = math.rad((i / segments) * 360)
						table.insert(circle, {
							x = x + math.cos(angle) * cursorSize,
							y = y + math.sin(angle) * cursorSize
						})
					end
					surface.DrawPoly(circle)
				end
			elseif self.showingCharLoadPanel and IsValid(self.loadCharacterPanel) and self.loadCharacterPanel:IsShowing() then
				-- Draw both main menu and character load panel side by side
				self.mainPanel:SetPos(0, 0)
				self.mainPanel:PaintManual()
				
				-- Draw character load panel to the right with spacing
				self.loadCharacterPanel:SetPos(650, 0)
				self.loadCharacterPanel:PaintManual()
				
				-- Draw confirmation dialog if showing
				if IsValid(self.loadCharacterPanel.confirmDialog) and self.loadCharacterPanel.confirmDialog:IsShowing() then
					self.loadCharacterPanel.confirmDialog:PaintManual()
				end
				
				-- Draw cursor on the character load panel
				local loadX, loadY, loadHit = self:GetLookPos(self.loadCharacterPanel, 650)
				
				-- Draw cursor if within character load panel bounds
				if loadHit then
					local cursorSize = 12
					local segments = 32
					
					surface.SetDrawColor(255, 255, 255, self.cursorAlpha)
					draw.NoTexture()
					local circle = {}
					for i = 0, segments do
						local angle = math.rad((i / segments) * 360)
						table.insert(circle, {
							x = loadX + 650 + math.cos(angle) * cursorSize,
							y = loadY + math.sin(angle) * cursorSize
						})
					end
					surface.DrawPoly(circle)
				end
			elseif self.showingCharCreatePanel and IsValid(self.newCharacterPanel) and self.newCharacterPanel:IsShowing() then
				-- Draw both main menu and character creation panel side by side
				self.mainPanel:SetPos(0, 0)
				self.mainPanel:PaintManual()
				
				-- Draw character creation panel to the right with spacing
				self.newCharacterPanel:SetPos(650, 0)
				self.newCharacterPanel:PaintManual()
				
				-- Draw cursor on the character creation panel
				local charX, charY, charHit = self:GetLookPos(self.newCharacterPanel, 650)
				
				-- Draw cursor if within character creation panel bounds
				if charHit then
					local cursorSize = 12
					local segments = 32
					
					surface.SetDrawColor(255, 255, 255, self.cursorAlpha)
					draw.NoTexture()
					local circle = {}
					for i = 0, segments do
						local angle = math.rad((i / segments) * 360)
						table.insert(circle, {
							x = charX + 650 + math.cos(angle) * cursorSize,
							y = charY + math.sin(angle) * cursorSize
						})
					end
					surface.DrawPoly(circle)
				end
			else
				-- Draw main menu
				self.mainPanel:SetPos(0, 0)
				self.mainPanel:PaintManual()
				
				-- Draw cursor ONLY within panel bounds
				local x, y, hit = self:GetLookPos(self.mainPanel, 0)
				if hit then
					local cursorSize = 12
					local segments = 32
					
					surface.SetDrawColor(255, 255, 255, self.cursorAlpha)
					draw.NoTexture()
					local circle = {}
					for i = 0, segments do
						local angle = math.rad((i / segments) * 360)
						table.insert(circle, {
							x = x + math.cos(angle) * cursorSize,
							y = y + math.sin(angle) * cursorSize
						})
					end
					surface.DrawPoly(circle)
				end
			end
		cam.End3D2D()
	cam.End3D()
end

function PANEL:PostRenderVGUI()
end

function PANEL:ShowCommunityPopup()
	self.showingCommunityPanel = true
end

function PANEL:CloseCommunityPanel()
	self.showingCommunityPanel = false
	-- Reset button hover states
	if IsValid(self.communityPanel) then
		for _, btn in ipairs(self.communityPanel.buttons or {}) do
			if IsValid(btn) then
				btn:SetHovered(false)
			end
		end
	end
end

function PANEL:ShowCreditsPopup()
	-- Disable custom cursor
	self.customCursorEnabled = false
	
	-- Stop menu music
	if IsValid(self.channel) then
		self.channel:Stop()
		self.channel = nil
	end
	
	-- Create fullscreen credits panel
	if IsValid(self.creditsPanel) then
		self.creditsPanel:Remove()
	end
	
	self.creditsPanel = vgui.Create("ixCharMenuCredits")
	self.creditsPanel:MakePopup()
	self.creditsPanel:SetKeyboardInputEnabled(true)
	self.creditsPanel:SetMouseInputEnabled(false)
	
	-- Store reference to parent for ESC key handling
	self.creditsPanel.parentMenu = self
end

function PANEL:CloseCreditsPanel()
	-- Remove credits panel
	if IsValid(self.creditsPanel) then
		self.creditsPanel:Remove()
		self.creditsPanel = nil
	end
	
	-- Re-enable custom cursor
	self:EnableCustomCursor()
	
	-- Restart menu music
	self:PlayMusic()
end

function PANEL:OnKeyCodeTyped(keyCode)
	-- Forward keyboard input to string request panel if it's showing
	if self.showingCharCreatePanel and IsValid(self.newCharacterPanel) and self.newCharacterPanel.showingStringRequest then
		if IsValid(self.newCharacterPanel.stringRequestPanel) then
			return self.newCharacterPanel.stringRequestPanel:OnKeyCodeTyped(keyCode)
		end
	end
	
	return false
end

function PANEL:OnChar(char)
	-- Forward character input to string request panel if it's showing
	if self.showingCharCreatePanel and IsValid(self.newCharacterPanel) and self.newCharacterPanel.showingStringRequest then
		if IsValid(self.newCharacterPanel.stringRequestPanel) then
			return self.newCharacterPanel.stringRequestPanel:OnChar(char)
		end
	end
	
	return false
end

function PANEL:CloseCharCreatePanel()
	self.showingCharCreatePanel = false
	if IsValid(self.newCharacterPanel) then
		self.newCharacterPanel:Hide()
	end
end

function PANEL:CloseCharLoadPanel()
	self.showingCharLoadPanel = false
	if IsValid(self.loadCharacterPanel) then
		self.loadCharacterPanel:Hide()
	end
end

function PANEL:ShowNotice(type, text)
	if IsValid(self.notice) then
		self.notice:SetType(type)
		self.notice:SetText(text)
		self.notice:Show()
	end
end

function PANEL:HideNotice()
	if IsValid(self.notice) and !self.notice:GetHidden() then
		self.notice:Slide("up", 0.5, true)
	end
end

function PANEL:OnCharacterDeleted(character)
	-- Delegate to the load character panel if it exists and is showing
	if IsValid(self.loadCharacterPanel) and self.loadCharacterPanel.OnCharacterDeleted then
		self.loadCharacterPanel:OnCharacterDeleted(character)
	end
	
	-- If no characters left, we might want to show the main panel
	if #ix.characters == 0 then
		self.showingCharLoadPanel = false
	end
	
	-- Update button visibility (CREATE CHARACTER might be available again)
	if IsValid(self.mainPanel) then
		self.mainPanel:UpdateReturnButton()
	end
	
	-- Note: If this was the current character, the flag and button update
	-- will have already been handled by the ixCurrentCharDeleted network message
end

-- Removed hook.Add("PostRenderVGUI", ...) as it was redundant and potentially conflicting

function PANEL:OnRemove()
	-- Stop music channel when menu is removed
	if (IsValid(self.channel)) then
		self.channel:Stop()
		self.channel = nil
	end
	
	-- Clean up cursor hiding hooks
	hook.Remove("Think", "ixCharMenu_HideCursor")
	hook.Remove("PostRenderVGUI", "ixCharMenu_HideCursor")
end

vgui.Register("ixCharMenu", PANEL, "EditablePanel")
