local PANEL = {}

-- Monochrome modern color palette
local C = {
	bg = Color(10, 10, 10, 245),
	bgHeader = Color(14, 14, 14, 250),
	bgSidebar = Color(12, 12, 12, 245),
	bgContent = Color(11, 11, 11, 245),
	bgCard = Color(22, 22, 22, 220),
	bgCardHi = Color(30, 30, 30, 40),
	bgButton = Color(28, 28, 28, 200),
	bgButtonHover = Color(36, 36, 36, 220),
	bgButtonActive = Color(42, 42, 42, 240),
	bgInput = Color(18, 18, 18, 220),
	bgIcon = Color(25, 25, 25, 200),

	border = Color(40, 40, 40, 100),
	borderMed = Color(55, 55, 55, 120),
	borderBright = Color(75, 75, 75, 150),
	borderDim = Color(30, 30, 30, 80),

	text = Color(210, 210, 210),
	textSecondary = Color(145, 145, 145),
	textMuted = Color(100, 100, 100),
	textBright = Color(235, 235, 235),
	textDark = Color(60, 60, 60),

	accent = Color(200, 195, 185),
	accentGlow = Color(200, 195, 185, 30),

	fuel = Color(120, 120, 120, 180),
	fuelHi = Color(160, 160, 160, 60),
	fuelLow = Color(160, 80, 80, 100),

	ingAvailable = Color(175, 175, 175),
	ingMissing = Color(85, 85, 85),

	shadow = Color(0, 0, 0, 50),
	shadowLight = Color(0, 0, 0, 40),
}

local function SetupButtonSounds(btn, isTransition)
	if (!IsValid(btn)) then return end
	local oldOnCursorEntered = btn.OnCursorEntered
	btn.OnCursorEntered = function(this, ...)
		if (this.IsUnclickable and this:IsUnclickable()) then return end

		surface.PlaySound("helix/ui/rollover.wav")
		if (oldOnCursorEntered) then oldOnCursorEntered(this, ...) end
	end

	local oldDoClick = btn.DoClick
	btn.DoClick = function(this, ...)
		if (this.IsUnclickable and this:IsUnclickable()) then return end

		if (isTransition) then
			surface.PlaySound("helix/ui/whoosh" .. math.random(1, 6) .. ".wav")
		else
			surface.PlaySound("helix/ui/press.wav")
		end
		if (oldDoClick) then oldDoClick(this, ...) end
	end
end

function PANEL:Init()
	self:SetSize(ScrW() * 0.75, ScrH() * 0.65)
	self:Center()
	self:MakePopup()

	-- Header
	self.header = self:Add("Panel")
	self.header:Dock(TOP)
	self.header:SetTall(48)
	self.header:DockPadding(16, 0, 16, 0)
	self.header.Paint = function(_, w, h)
		draw.RoundedBox(0, 0, 0, w, h, C.bgHeader)
		surface.SetDrawColor(C.borderMed)
		surface.DrawRect(0, h - 1, w, 1)
		draw.SimpleText("CAMPFIRE", "BlackwatchTitleFont16", 16, h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	-- Tab Container inside Header (aligned to the right)
	local tabContainer = self.header:Add("Panel")
	tabContainer:Dock(RIGHT)
	tabContainer:SetWide(200)
	tabContainer:DockPadding(0, 10, 0, 10)

	-- Sidebar
	self.sidebar = self:Add("Panel")
	self.sidebar:Dock(LEFT)
	self.sidebar:SetWide(260)
	self.sidebar:DockPadding(16, 16, 16, 16)
	self.sidebar.Paint = function(_, w, h)
		draw.RoundedBox(0, 0, 0, w, h, C.bgSidebar)
		surface.SetDrawColor(C.borderDim)
		surface.DrawRect(w - 1, 0, 1, h)
	end

	self.statusLabel = self.sidebar:Add("DLabel")
	self.statusLabel:SetFont("BlackwatchGenericFont10")
	self.statusLabel:SetTextColor(C.textMuted)
	self.statusLabel:SetText("STATUS")
	self.statusLabel:SizeToContents()
	self.statusLabel:Dock(TOP)
	self.statusLabel:DockMargin(0, 0, 0, 6)

	self.statusIndicator = self.sidebar:Add("Panel")
	self.statusIndicator:Dock(TOP)
	self.statusIndicator:SetTall(44)
	self.statusIndicator:DockMargin(0, 0, 0, 20)
	self.statusIndicator.Paint = function(_, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)
		local slots = self.entity:GetNetVar("slots", {})
		local bCooking = false
		for i = 1, 2 do
			if (slots[i] and slots[i].recipeID) then
				bCooking = true
				break
			end
		end

		if (active) then
			local pulse = bCooking and (math.sin(RealTime() * 3) * 0.5 + 0.5) * 15 + 10 or 10
			draw.RoundedBox(8, -2, -2, w + 4, h + 4, Color(200, 195, 185, pulse))
		end

		draw.RoundedBox(8, 0, 0, w, h, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))
		draw.RoundedBox(8, 0, 0, w, h / 2, Color(45, 45, 45, active and 40 or 20))
		draw.RoundedBox(8, 0, 0, w, h, active and C.borderBright or C.border)
		draw.RoundedBox(8, 1, 1, w - 2, h - 2, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))

		local txt, clr
		if (bCooking) then
			txt = "COOKING IN PROGRESS"
			clr = C.accent
		else
			txt = active and "BURNING / LIT" or "UNLIT / COLD"
			clr = active and C.accent or C.textMuted
		end
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.tempLabel = self.sidebar:Add("DLabel")
	self.tempLabel:SetFont("BlackwatchGenericFont10")
	self.tempLabel:SetTextColor(C.textMuted)
	self.tempLabel:SetText("TEMPERATURE")
	self.tempLabel:SizeToContents()
	self.tempLabel:Dock(TOP)
	self.tempLabel:DockMargin(0, 0, 0, 6)

	self.tempBar = self.sidebar:Add("Panel")
	self.tempBar:Dock(TOP)
	self.tempBar:SetTall(20)
	self.tempBar:DockMargin(0, 0, 0, 16)
	self.tempBar.Paint = function(_, w, h)
		if (!IsValid(self.entity)) then return end
		local temp = self.entity:GetNetVar("temperature", 20)
		local maxTemp = 300

		draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
		draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgInput)

		local fillW = math.max(0, (temp / maxTemp) * (w - 4))
		if (fillW > 0) then
			local r = math.Clamp((temp - 50) * 1.5, 50, 220)
			local g = math.Clamp(150 - (temp - 100), 50, 150)
			local b = math.Clamp(255 - temp, 50, 255)
			draw.RoundedBox(4, 2, 2, fillW, h - 4, Color(r, g, b, 180))
			draw.RoundedBox(4, 2, 2, fillW, (h - 4) / 2, Color(255, 255, 255, 30))
		end

		draw.SimpleText(string.format("%d°C", temp), "BlackwatchGenericFont8", w / 2, h / 2, C.textBright, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.fuelLabel = self.sidebar:Add("DLabel")
	self.fuelLabel:SetFont("BlackwatchGenericFont10")
	self.fuelLabel:SetTextColor(C.textMuted)
	self.fuelLabel:SetText("FUEL")
	self.fuelLabel:SizeToContents()
	self.fuelLabel:Dock(TOP)
	self.fuelLabel:DockMargin(0, 0, 0, 6)

	self.fuelBar = self.sidebar:Add("Panel")
	self.fuelBar:Dock(TOP)
	self.fuelBar:SetTall(20)
	self.fuelBar:DockMargin(0, 0, 0, 24)
	self.fuelBar.Paint = function(_, w, h)
		if (!IsValid(self.entity)) then return end
		local fuel = self.entity:GetNetVar("fuel", 0)

		draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
		draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgInput)

		local fillW = math.max(0, (fuel / 100) * (w - 4))
		if (fillW > 0) then
			local fillColor = fuel <= 20 and C.fuelLow or C.fuel
			draw.RoundedBox(4, 2, 2, fillW, h - 4, fillColor)
			draw.RoundedBox(4, 2, 2, fillW, (h - 4) / 2, C.fuelHi)
		end

		draw.SimpleText(string.format("%d%% WOOD", fuel), "BlackwatchGenericFont8", w / 2, h / 2, fuel > 20 and C.textSecondary or C.fuelLow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.toggleBtn = self.sidebar:Add("DButton")
	self.toggleBtn:SetText("")
	self.toggleBtn:SetTall(40)
	self.toggleBtn:Dock(TOP)
	self.toggleBtn:DockMargin(0, 0, 0, 8)
	self.toggleBtn.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local active = self.entity:GetNetVar("active", false)
		local hover = this:IsHovered()

		draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
		local bg = hover and C.bgButtonHover or C.bgButton
		draw.RoundedBox(4, 0, 0, w, h, bg)
		draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
		local border = hover and C.borderBright or C.borderMed
		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
		surface.SetDrawColor(active and Color(200, 80, 80, 60) or Color(180, 180, 180, hover and 60 or 40))
		surface.DrawRect(0, 4, 3, h - 8)

		local txt = active and "EXTINGUISH FIRE" or "IGNITE FIRE"
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.toggleBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingCampfireIgnite")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end
	SetupButtonSounds(self.toggleBtn)

	self.refuelBtn = self.sidebar:Add("DButton")
	self.refuelBtn:SetText("")
	self.refuelBtn:SetTall(40)
	self.refuelBtn:Dock(TOP)
	self.refuelBtn:DockMargin(0, 0, 0, 8)
	self.refuelBtn.Paint = function(this, w, h)
		local hover = this:IsHovered()

		draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
		local bg = hover and C.bgButtonHover or C.bgButton
		draw.RoundedBox(4, 0, 0, w, h, bg)
		draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
		local border = hover and C.borderBright or C.borderMed
		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
		surface.SetDrawColor(hover and Color(180, 180, 180, 60) or Color(140, 140, 140, 40))
		surface.DrawRect(0, 4, 3, h - 8)

		draw.SimpleText("ADD WOOD", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.refuelBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingCampfireAddWood")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end
	SetupButtonSounds(self.refuelBtn)

	-- Install Grill button (shown when no grill is installed)
	self.installGrillBtn = self.sidebar:Add("DButton")
	self.installGrillBtn:SetText("")
	self.installGrillBtn:SetTall(40)
	self.installGrillBtn:Dock(TOP)
	self.installGrillBtn:DockMargin(0, 0, 0, 8)
	self.installGrillBtn.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local grillInstalled = self.entity:GetNetVar("grillInstalled", false)
		this:SetVisible(!grillInstalled)
	end
	self.installGrillBtn.Paint = function(this, w, h)
		local hover = this:IsHovered()
		local bg = hover and C.bgButtonHover or C.bgButton
		draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
		draw.RoundedBox(4, 0, 0, w, h, bg)
		draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
		local border = hover and C.borderBright or C.borderMed
		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
		surface.SetDrawColor(hover and Color(180, 180, 180, 60) or Color(140, 140, 140, 40))
		surface.DrawRect(0, 4, 3, h - 8)
		draw.SimpleText("INSTALL GRILL", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.installGrillBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingCampfireInstallGrill")
				net.WriteEntity(self.entity)
			net.SendToServer()
			timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
		end
	end
	SetupButtonSounds(self.installGrillBtn)

	-- Close button at bottom of sidebar
	self.closeBtn = self.sidebar:Add("DButton")
	self.closeBtn:SetText("")
	self.closeBtn:SetTall(40)
	self.closeBtn:Dock(BOTTOM)
	self.closeBtn:DockMargin(0, 24, 0, 0)
	self.closeBtn.Paint = function(this, w, h)
		local hover = this:IsHovered()
		draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
		local bg = hover and C.bgButtonHover or C.bgButton
		draw.RoundedBox(4, 0, 0, w, h, bg)
		draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
		local border = hover and C.borderBright or C.borderMed
		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
		surface.SetDrawColor(hover and Color(180, 60, 60, 60) or Color(140, 60, 60, 40))
		surface.DrawRect(0, 4, 3, h - 8)
		draw.SimpleText("CLOSE MENU", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.textSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.closeBtn.DoClick = function()
		self:Remove()
	end
	SetupButtonSounds(self.closeBtn)

	-- Content
	self.content = self:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockPadding(16, 16, 16, 16)
	self.content.Paint = function(_, w, h)
		draw.RoundedBox(0, 0, 0, w, h, C.bgContent)
	end

	-- Setup Tabs
	self.activeTab = ix.gui.lastCampfireTab or "recipes"

	local function CreateTabButton(label, tabID)
		local btn = tabContainer:Add("DButton")
		btn:SetText("")
		btn:SetWide(90)
		btn:Dock(RIGHT)
		btn:DockMargin(4, 0, 4, 0)
		btn.Paint = function(this, w, h)
			local active = (self.activeTab == tabID)
			local hover = this:IsHovered()

			local bg = active and C.bgButtonActive or (hover and C.bgButtonHover or C.bgButton)
			draw.RoundedBox(4, 0, 0, w, h, bg)
			draw.RoundedBox(4, 0, 0, w, h, active and C.borderBright or C.borderMed)
			draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)

			local txtColor = active and C.accent or (hover and C.textBright or C.textSecondary)
			draw.SimpleText(label, "BlackwatchGenericFont10", w / 2, h / 2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
		btn.DoClick = function()
			if (self.activeTab != tabID) then
				self.activeTab = tabID
				self:BuildActiveTab()
			end
		end
		SetupButtonSounds(btn, true)
	end

	CreateTabButton("GRILL", "slots")
	CreateTabButton("RECIPES", "recipes")
end

function PANEL:SetEntity(entity)
	self.entity = entity
	self:BuildActiveTab()
end

function PANEL:Think()
	local char = LocalPlayer():GetCharacter()
	if (!char) then
		self:Remove()
		return
	end

	if (IsValid(self.entity)) then
		local curSlots = self.entity:GetNetVar("slots")
		local hash = ""
		if (curSlots) then
			for i = 1, 2 do
				local s = curSlots[i]
				if (s) then
					hash = hash .. i .. "_" .. tostring(s.tool) .. "_" .. tostring(s.recipeID) .. "_" .. math.floor(s.progress or 0) .. "_" .. tostring(s.actionType) .. "_" .. tostring(s.hasOil) .. "|"
				end
			end
		end

		if (self.lastSlotsHash != hash) then
			self.lastSlotsHash = hash
			self:BuildActiveTab()
		end
	end
end

function PANEL:OnRemove()
	ix.gui.campfireMenu = nil
	ix.gui.lastCampfireTab = self.activeTab
end

function PANEL:BuildActiveTab()
	if (!IsValid(self.entity) or !IsValid(self.content)) then return end
	self.content:Clear()

	local char = LocalPlayer():GetCharacter()
	if (!char) then return end
	local inv = char:GetInventory()
	if (!inv) then return end

	if (self.activeTab == "recipes") then
		-- ----------------------------------------------------
		-- RECIPES VIEW
		-- ----------------------------------------------------
		self.recipesLabel = self.content:Add("DLabel")
		self.recipesLabel:SetFont("BlackwatchTitleFont14")
		self.recipesLabel:SetTextColor(C.text)
		self.recipesLabel:SetText("AVAILABLE RECIPES")
		self.recipesLabel:SizeToContents()
		self.recipesLabel:Dock(TOP)
		self.recipesLabel:DockMargin(0, 0, 0, 12)

		self.methodFilter = nil
		self.methodBar = self.content:Add("Panel")
		self.methodBar:Dock(TOP)
		self.methodBar:SetTall(34)
		self.methodBar:DockMargin(0, 0, 0, 12)
		self.methodBar.Paint = function(_, w, h)
			draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
			draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
			draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgInput)
		end

		local campfireMethods = {
			{ id = nil, label = "ALL" },
			{ id = "grill", label = "GRILL" },
			{ id = "pot", label = "POT" },
			{ id = "raw", label = "RAW" }
		}

		for _, method in ipairs(campfireMethods) do
			local btn = self.methodBar:Add("DButton")
			btn:SetText("")
			btn:SetWide(72)
			btn:Dock(LEFT)
			btn:DockMargin(4, 4, 4, 4)
			btn.methodID = method.id
			btn.Paint = function(this, w, h)
				local active = self.methodFilter == this.methodID
				local hover = this:IsHovered()

				if (active) then
					draw.RoundedBox(3, 0, 0, w, h, C.bgButtonActive)
					draw.RoundedBox(3, 0, 0, w, h, C.borderBright)
					draw.RoundedBox(3, 1, 1, w - 2, h - 2, C.bgButtonActive)
					draw.RoundedBox(3, 1, 1, w - 2, h / 2, Color(60, 60, 60, 50))
					surface.SetDrawColor(C.accent)
					surface.DrawRect(1, 6, 2, h - 12)
				else
					local bg = hover and C.bgButtonHover or C.bgButton
					draw.RoundedBox(3, 0, 0, w, h, bg)
					draw.RoundedBox(3, 0, 0, w, h / 2, Color(50, 50, 50, hover and 40 or 20))
					if (hover) then
						draw.RoundedBox(3, 0, 0, w, h, C.borderMed)
						draw.RoundedBox(3, 1, 1, w - 2, h - 2, bg)
					end
				end

				local txtColor = active and C.accent or (hover and C.textBright or C.textSecondary)
				draw.SimpleText(method.label, "BlackwatchGenericFont8", w / 2, h / 2, txtColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			btn.DoClick = function()
				if (self.methodFilter == btn.methodID) then
					self.methodFilter = nil
				else
					self.methodFilter = btn.methodID
				end
				self:PopulateRecipes()
			end
			SetupButtonSounds(btn, true)
		end

		self.scroll = self.content:Add("DScrollPanel")
		self.scroll:Dock(FILL)

		local bar = self.scroll:GetVBar()
		bar:SetWide(6)
		bar.Paint = function(_, w, h) end
		bar.btnUp.Paint = function(_, w, h) end
		bar.btnDown.Paint = function(_, w, h) end
		bar.btnGrip.Paint = function(_, w, h)
			draw.RoundedBox(3, 0, 0, w, h, C.borderBright)
			draw.RoundedBox(3, 1, 1, w - 2, h - 2, Color(80, 80, 80, 150))
		end

		self:PopulateRecipes()
	elseif (self.activeTab == "slots") then
		-- ----------------------------------------------------
		-- CAMPFIRE SLOTS DASHBOARD
		-- ----------------------------------------------------
		local hasGrill = self.entity:GetNetVar("grillInstalled", false)
		local active = self.entity:GetNetVar("active", false)

		if (!hasGrill) then
			local banner = self.content:Add("Panel")
			banner:Dock(TOP)
			banner:SetTall(40)
			banner:DockMargin(0, 0, 0, 12)
			banner.Paint = function(_, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(80, 20, 20, 220))
				draw.RoundedBox(4, 0, 0, w, h, Color(200, 60, 60, 100))
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(40, 10, 10, 220))
				draw.SimpleText("INSTALL GRILL TO START COOKING", "BlackwatchTitleFont8", w / 2, h / 2, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		-- Lockout banner if campfire is cold/unlit
		if (!active) then
			local banner = self.content:Add("Panel")
			banner:Dock(TOP)
			banner:SetTall(32)
			banner:DockMargin(0, 0, 0, 12)
			banner.Paint = function(_, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(80, 20, 20, 220))
				draw.RoundedBox(4, 0, 0, w, h, Color(200, 60, 60, 100))
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(40, 10, 10, 220))
				draw.SimpleText("LIGHT THE CAMPFIRE TO START COOKING", "BlackwatchTitleFont8", w / 2, h / 2, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		if (!hasGrill) then
			local installBtn = self.content:Add("DButton")
			installBtn:SetText("")
			installBtn:SetTall(44)
			installBtn:Dock(TOP)
			installBtn:DockMargin(0, 0, 0, 16)
			installBtn.Paint = function(this, w, h)
				local hover = this:IsHovered()
				local bg = hover and C.bgButtonHover or C.bgButton
				draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
				draw.RoundedBox(4, 0, 0, w, h, bg)
				draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
				local border = hover and C.borderBright or C.borderMed
				draw.RoundedBox(4, 0, 0, w, h, border)
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
				draw.SimpleText("INSTALL GRILL", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
			installBtn.DoClick = function()
				if (IsValid(self.entity)) then
					net.Start("ixCookingCampfireInstallGrill")
						net.WriteEntity(self.entity)
					net.SendToServer()
					timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
				end
			end
			SetupButtonSounds(installBtn)
		end

		self.slotsLabel = self.content:Add("DLabel")
		self.slotsLabel:SetFont("BlackwatchTitleFont14")
		self.slotsLabel:SetTextColor(C.text)
		self.slotsLabel:SetText("CAMPFIRE GRILL")
		self.slotsLabel:SizeToContents()
		self.slotsLabel:Dock(TOP)
		self.slotsLabel:DockMargin(0, 0, 0, 16)

		self.slotsGrid = self.content:Add("DIconLayout")
		self.slotsGrid:Dock(FILL)
		self.slotsGrid:SetSpaceX(14)
		self.slotsGrid:SetSpaceY(14)

		local slots = self.entity:GetNetVar("slots", {})
		local gridW = (self:GetWide() - 260 - 48 - 14) / 2

		for i = 1, 2 do
			local slotPanel = self.slotsGrid:Add("Panel")
			local slotID = i
			slotPanel:SetSize(gridW, 190)
			slotPanel.Paint = function(_, w, h)
				draw.RoundedBox(6, 0, 0, w, h, C.bgCard)
				draw.RoundedBox(6, 0, 0, w, h, C.border)
				draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bgCard)
				
				local slot = slots[slotID]
				if (slot and slot.recipeID) then
					surface.SetDrawColor(240, 100, 30, 40)
					surface.DrawRect(0, 6, 3, h - 12)
				end
			end

			local title = slotPanel:Add("DLabel")
			title:SetFont("BlackwatchTitleFont10")
			title:SetTextColor(C.accent)
			title:SetText(string.format("GRILL SLOT %d", i))
			title:SizeToContents()
			title:SetPos(12, 10)

		-- Tool Attachment
		local toolBtn = slotPanel:Add("DButton")
		toolBtn:SetSize(gridW - 32, 28)
		toolBtn:SetPos(16, 40)
		toolBtn:SetText("")
		toolBtn.IsUnclickable = function() return !hasGrill end
		toolBtn.Paint = function(this, w, h)
			local hover = this:IsHovered()
			local slot = slots[slotID]
			local toolID = slot and slot.tool
			local bg = hover and C.bgButtonHover or C.bgButton

			draw.RoundedBox(4, 0, 0, w, h, bg)
			draw.RoundedBox(4, 0, 0, w, h, C.borderDim)

			local txt = "INSTALL COOKWARE"
			local txtCol = C.textSecondary
			if (toolID) then
				local itemTable = ix.item.list[toolID]
				txt = (itemTable and itemTable.name or toolID):upper()
				txtCol = Color(120, 200, 255)
			end
			draw.SimpleText(txt, "BlackwatchGenericFont8", w / 2, h / 2, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
			local slotID = i
			toolBtn.DoClick = function()
				local slot = slots[slotID]
				local toolID = slot and slot.tool
				if (toolID) then
					net.Start("ixCookingStoveSlotTool")
						net.WriteEntity(self.entity)
						net.WriteUInt(slotID, 4)
						net.WriteString("eject")
					net.SendToServer()
					timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
				else
					local menu = DermaMenu()
					local hasAny = false

					if (inv) then
						local found = {}
						for _, item in pairs(inv:GetItems()) do
							if (item.uniqueID == "frying_pan" or item.uniqueID == "cooking_pot" or item.uniqueID == "kettle" or item.uniqueID == "coffee_maker") then
								found[item.uniqueID] = item.name
							end
						end

						for uid, name in pairs(found) do
							hasAny = true
							menu:AddOption(name, function()
								net.Start("ixCookingStoveSlotTool")
									net.WriteEntity(self.entity)
									net.WriteUInt(slotID, 4)
									net.WriteString("insert")
									net.WriteString(uid)
								net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
							end)
						end
					end

					if (!hasAny) then
						menu:AddOption("No campfire cookware ready!", function() end):SetDisabled(true)
					end

					menu:Open()
				end
			end
			SetupButtonSounds(toolBtn)

			-- Handle Cooking Slots Info
			if (slot and slot.recipeID) then
				local recipe = nil
				local PLUGIN = ix.plugin.Get("cooking")
				for _, r in ipairs(PLUGIN.recipes) do
					if (r.uniqueID == slot.recipeID) then
						recipe = r
						break
					end
				end

				if (recipe) then
					local progLabel = slotPanel:Add("DLabel")
					progLabel:SetFont("BlackwatchGenericFont8")
					progLabel:SetTextColor(C.textSecondary)
					progLabel:SetText(recipe.name:upper() .. " - " .. math.Round(slot.progress or 0) .. "%")
					progLabel:SizeToContents()
					progLabel:SetPos(16, 116)

					local perfectionLabel = slotPanel:Add("DLabel")
					perfectionLabel:SetFont("BlackwatchGenericFont8")
					perfectionLabel:SetTextColor(Color(120, 200, 255))
					perfectionLabel:SetText("Quality: " .. math.Round(slot.perfection or 100) .. "%")
					perfectionLabel:SizeToContents()
					perfectionLabel:SetPos(16, 96)

					local progressH = slotPanel:Add("Panel")
					progressH:SetSize(gridW - 32, 14)
					progressH:SetPos(16, 136)
					progressH.Paint = function(_, w, h)
						local progress = slot.progress or 0
						draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
						
						local fillW = math.max(0, (progress / 200) * (w - 4))
						if (fillW > 0) then
							local col = Color(150, 150, 220)
							local stateText = "UNDERCOOKED"
							if (progress >= 65 and progress <= 95) then
								col = Color(80, 220, 80)
								stateText = "PERFECT!"
							elseif (progress > 95 and progress <= 130) then
								col = Color(220, 120, 50)
								stateText = "OVERCOOKED"
							elseif (progress > 130) then
								col = Color(220, 50, 50)
								stateText = "BURNED"
							end

							if (stateText == "PERFECT!") then
								local flash = math.abs(math.sin(RealTime() * 8)) * 40
								col = Color(col.r, col.g + flash, col.b)
							end

							draw.RoundedBox(4, 2, 2, fillW, h - 4, Color(col.r, col.g, col.b, 180))
							draw.SimpleText(stateText, "BlackwatchGenericFont8", w / 2, h / 2, C.textBright, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
					end

					-- Spatula action or retrieve
					if (slot.actionType) then
                    local actBtn = slotPanel:Add("DButton")
                    actBtn:SetSize(gridW - 98, 24)
                    actBtn:SetPos(16, 156)
                    actBtn:SetText("")
                    actBtn.IsUnclickable = function() return !hasGrill end
                    actBtn.Paint = function(this, w, h)
                        local flash = math.abs(math.sin(RealTime() * 8)) * 40
                        draw.RoundedBox(4, 0, 0, w, h, Color(240, 100 + flash, 30))
                        draw.SimpleText(slot.actionType:upper() .. " NOW!", "BlackwatchTitleFont8", w / 2, h / 2, C.textBright, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
						local slotID = i
						actBtn.DoClick = function()
							net.Start("ixCookingStoveActiveAction")
								net.WriteEntity(self.entity)
								net.WriteUInt(slotID, 4)
							net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(actBtn)

                    local takeOut = slotPanel:Add("DButton")
                    takeOut:SetSize(60, 24)
                    takeOut:SetPos(gridW - 76, 156)
                    takeOut:SetText("")
                    takeOut.IsUnclickable = function() return !hasGrill end
                    takeOut.Paint = function(this, w, h)
                        local hover = this:IsHovered()
                        draw.RoundedBox(4, 0, 0, w, h, hover and C.bgButtonHover or C.bgButton)
                        draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
                        draw.SimpleText("RETRIEVE", "BlackwatchGenericFont8", w / 2, h / 2, C.textSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    end
						local retrieveSlotID = i
						takeOut.DoClick = function()
							net.Start("ixCookingStoveRetrieveSlot")
								net.WriteEntity(self.entity)
								net.WriteUInt(retrieveSlotID, 4)
							net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(takeOut)
                    else
                        local takeOut = slotPanel:Add("DButton")
                        takeOut:SetSize(gridW - 32, 24)
                        takeOut:SetPos(16, 156)
                        takeOut:SetText("")
                        takeOut.IsUnclickable = function() return !hasGrill end
                        takeOut.Paint = function(this, w, h)
                            local hover = this:IsHovered()
                            draw.RoundedBox(4, 0, 0, w, h, hover and C.bgButtonHover or C.bgButton)
                            draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
                            draw.SimpleText("TAKE OUT FOOD", "BlackwatchGenericFont8", w / 2, h / 2, C.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                        end
						local retrieveSlotID = i
						takeOut.DoClick = function()
							net.Start("ixCookingStoveRetrieveSlot")
								net.WriteEntity(self.entity)
								net.WriteUInt(retrieveSlotID, 4)
							net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(takeOut)
					end
				end
			else
				if (slot and slot.tool) then
					-- Cookware installed but idle. Show oil option!
					local oilBtn = slotPanel:Add("DButton")
					oilBtn:SetSize(gridW - 32, 24)
					oilBtn:SetPos(16, 156)
					oilBtn:SetText("")
                    oilBtn.IsUnclickable = function()
                        local slot = slots[slotID]
                        return !hasGrill or !slot or slot.hasOil
                    end
					oilBtn.Paint = function(this, w, h)
						local hover = this:IsHovered()
						local slot = slots[slotID]
						local hasOil = slot and slot.hasOil
						local bg = hasOil and Color(20, 20, 20, 100) or (hover and C.bgButtonHover or C.bgButton)

						draw.RoundedBox(4, 0, 0, w, h, bg)
						draw.RoundedBox(4, 0, 0, w, h, hasOil and C.borderDim or C.borderMed)

						local txt = hasOil and "PREPPED WITH OIL" or "PREP WITH OIL"
						local txtCol = hasOil and Color(100, 180, 100) or (hover and C.textBright or C.textSecondary)
						draw.SimpleText(txt, "BlackwatchGenericFont8", w / 2, h / 2, txtCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
					oilBtn.DoClick = function()
						local slot = slots[slotID]
						if (slot and !slot.hasOil) then
							net.Start("ixCookingStoveAddOil")
								net.WriteEntity(self.entity)
								net.WriteUInt(slotID, 4)
							net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
					end
					SetupButtonSounds(oilBtn)
				end
			end
		end
	end
end

function PANEL:PopulateRecipes()
	self.scroll:Clear()

	local PLUGIN = ix.plugin.Get("cooking")
	if (!PLUGIN or !PLUGIN.recipes) then return end

	local inventoryItems = {}
	local char = LocalPlayer():GetCharacter()
	if (char) then
		local inv = char:GetInventory()
		if (inv) then
			for _, item in pairs(inv:GetItems()) do
				inventoryItems[item.uniqueID] = (inventoryItems[item.uniqueID] or 0) + 1
			end
		end
	end

	for _, recipe in ipairs(PLUGIN.recipes) do
		if (recipe.station != "campfire" and recipe.station != "both") then continue end
		if (self.methodFilter and recipe.method != self.methodFilter) then continue end

		local numIngredients = table.Count(recipe.ingredients)
		local cardH = math.max(120, 60 + 26 * numIngredients)

		local card = self.scroll:Add("Panel")
		card:Dock(TOP)
		card:SetTall(cardH)
		card:DockMargin(0, 0, 8, 8)
		card.canCook = false

		card.Paint = function(_, w, h)
			draw.RoundedBox(6, 2, 3, w, h, C.shadow)
			draw.RoundedBox(6, 0, 0, w, h, C.bgCard)
			draw.RoundedBox(6, 0, 0, w, h / 2, C.bgCardHi)
			draw.RoundedBox(6, 0, 0, w, h, C.border)
			draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bgCard)
			surface.SetDrawColor(card.canCook and Color(180, 180, 180, 40) or Color(80, 80, 80, 30))
			surface.DrawRect(0, 8, 3, h - 16)
		end

		-- Icon container
		local iconBg = card:Add("Panel")
		iconBg:SetSize(68, 68)
		iconBg.Paint = function(_, w, h)
			draw.RoundedBox(4, 0, 0, w, h, Color(30, 30, 30, 200))
			draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
			draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgIcon)
		end

		local spawnIcon = iconBg:Add("SpawnIcon")
		spawnIcon:SetSize(64, 64)
		spawnIcon:SetPos(2, 2)
		spawnIcon:SetModel(recipe.model)
		spawnIcon:SetToolTip(nil)
		spawnIcon:SetDisabled(true)

		-- Info labels
		local nameLbl = card:Add("DLabel")
		nameLbl:SetFont("BlackwatchTitleFont12")
		nameLbl:SetTextColor(C.text)
		nameLbl:SetText(recipe.name)

		local descLbl = card:Add("DLabel")
		descLbl:SetFont("BlackwatchGenericFont8")
		descLbl:SetTextColor(C.textSecondary)
		descLbl:SetText(recipe.description)
		descLbl:SetWrap(true)

		local timeLbl = card:Add("DLabel")
		timeLbl:SetFont("BlackwatchGenericFont8")
		timeLbl:SetTextColor(C.textMuted)
		timeLbl:SetText(string.format("Optimal Cook Time: %d min%s", recipe.cookTime, recipe.requiresOil and " | Recommends Oil" or ""))

		-- Right panel (ingredients + button)
		local rightPanel = card:Add("Panel")
		rightPanel.Paint = function() end

		local ingTitle = rightPanel:Add("DLabel")
		ingTitle:SetFont("BlackwatchGenericFont8")
		ingTitle:SetTextColor(C.textMuted)
		ingTitle:SetText("Ingredients")
		ingTitle:SizeToContents()

		local ingRows = {}
		local canCook = true

		for ingID, amount in pairs(recipe.ingredients) do
			local count = inventoryItems[ingID] or 0
			if (count < amount) then canCook = false end

			local name = ingID
			local itemTable = ix.item.list[ingID]
			if (itemTable) then name = itemTable.name end

			local ingRow = rightPanel:Add("DLabel")
			ingRow:SetFont("BlackwatchGenericFont8")
			ingRow:SetTextColor(count >= amount and C.ingAvailable or C.ingMissing)
			ingRow:SetText(string.format("• %s (%d/%d)", name, count, amount))
			ingRow:SetWrap(true)
			ingRow:SetAutoStretchVertical(true)
			table.insert(ingRows, ingRow)
		end

		card.canCook = canCook

		local cookBtn = rightPanel:Add("DButton")
		cookBtn:SetText("")
		cookBtn.IsUnclickable = function()
			if (!canCook or !IsValid(self.entity) or !self.entity:GetNetVar("active", false) or !self.entity:GetNetVar("grillInstalled", false)) then
				return true
			end
			-- Check if we have at least one slot with cookware installed but empty
			local slots = self.entity:GetNetVar("slots", {})
			local hasAnySlot = false
			for i = 1, 2 do
				local s = slots[i]
				if (s and s.tool and !s.recipeID) then
					hasAnySlot = true
					break
				end
			end
			return !hasAnySlot
		end
		cookBtn.Paint = function(this, w, h)
			local hover = this:IsHovered()
			local unclickable = this:IsUnclickable()

			if (unclickable) then
				draw.RoundedBox(4, 0, 0, w, h, Color(20, 20, 20, 100))
				draw.RoundedBox(4, 0, 0, w, h, Color(40, 40, 40, 60))
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(20, 20, 20, 100))
				draw.SimpleText("COOK", "BlackwatchGenericFont10", w / 2, h / 2, C.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			else
				draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
				local bg = hover and Color(45, 45, 45, 220) or C.bgButton
				draw.RoundedBox(4, 0, 0, w, h, bg)
				draw.RoundedBox(4, 0, 0, w, h / 2, Color(60, 60, 60, hover and 50 or 30))
				local border = hover and C.borderBright or C.borderMed
				draw.RoundedBox(4, 0, 0, w, h, border)
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
				draw.SimpleText("COOK", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end
		cookBtn.DoClick = function()
			if (!canCook) then
				return
			end
			if (!IsValid(self.entity) or !self.entity:GetNetVar("active", false)) then
				return
			end
			if (!self.entity:GetNetVar("grillInstalled", false)) then
				return
			end

			local menu = DermaMenu()
			local hasAnySlot = false
			local slots = self.entity:GetNetVar("slots", {})

			for i = 1, 2 do
				local slot = slots[i]
				if (slot and slot.tool and !slot.recipeID) then
					hasAnySlot = true
					local itemTable = ix.item.list[slot.tool]
					local toolName = itemTable and itemTable.name or slot.tool
					local optName = string.format("Cook in Slot %d (%s)", i, toolName)
					if (recipe.requiresOil) then
						if (slot.hasOil) then
							optName = optName .. " (Oil Prepped)"
						else
							optName = optName .. " (No Oil - Recommends Oil)"
						end
					end
					local slotID = i
					menu:AddOption(optName, function()
						net.Start("ixCookingStoveCookInSlot")
							net.WriteEntity(self.entity)
							net.WriteUInt(slotID, 4)
							net.WriteString(recipe.uniqueID)
						net.SendToServer()
						timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
					end)
				end
			end

			if (!hasAnySlot) then
				menu:AddOption("No cookware ready! Install cookware in a slot first.", function() end):SetDisabled(true)
			end

			menu:Open()
		end

		-- COOK button intentionally has no sound per design

		-- Responsive layout
		card.PerformLayout = function(this, w, h)
			local pad = 12
			local iconY = math.max(14, (h - 68) / 2)

			iconBg:SetPos(pad, iconY)

			local leftX = pad + 68 + 14
			local rightPanelW = 320
			local rightX = w - rightPanelW - pad
			local contentW = rightX - leftX - 14

			nameLbl:SetPos(leftX, 12)
			nameLbl:SetWide(contentW)
			nameLbl:SetTall(24)

			descLbl:SetPos(leftX, 38)
			descLbl:SetSize(contentW, math.max(30, h - 114))

			timeLbl:SetPos(leftX, h - 32)
			timeLbl:SetWide(contentW)
			timeLbl:SetTall(20)

			rightPanel:SetPos(rightX, 14)
			rightPanel:SetSize(rightPanelW, h - 28)

			ingTitle:SetPos(0, 0)
			ingTitle:SetWide(220)

			local ingY = 28
			local ingW = 220
			surface.SetFont("BlackwatchGenericFont8")
			for _, ingRow in ipairs(ingRows) do
				local text = ingRow:GetText()
				local textW, textH = surface.GetTextSize(text)
				local lines = math.max(1, math.ceil(textW / (ingW - 8)))
				local rowHeight = lines * textH + (lines - 1) * 2

				ingRow:SetWide(ingW)
				ingRow:SetPos(0, ingY)
				ingRow:SetTall(rowHeight)

				ingY = ingY + rowHeight + 4
			end

			cookBtn:SetPos(240, (h - 28 - 36) / 2)
			cookBtn:SetSize(80, 36)
		end
	end
end

function PANEL:Paint(w, h)
	ix.util.DrawBlurAt(0, 0, w, h)

	draw.RoundedBox(6, 0, 0, w, h, C.bg)
	draw.RoundedBox(6, 0, 0, w, h, C.border)
	draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bg)

	-- Subtle scanline texture
	surface.SetDrawColor(255, 255, 255, 2)
	for i = 0, h, 3 do
		surface.DrawLine(0, i, w, i)
	end
end

vgui.Register("ixCookingCampfireMenu", PANEL, "EditablePanel")
