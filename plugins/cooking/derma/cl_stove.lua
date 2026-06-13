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
		draw.SimpleText("GAS STOVE CONTROLS & RECIPES", "BlackwatchTitleFont16", 16, h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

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

	self.stationLabel = self.sidebar:Add("DLabel")
	self.stationLabel:SetFont("BlackwatchTitleFont14")
	self.stationLabel:SetTextColor(C.textSecondary)
	self.stationLabel:SetText("GAS STOVE")
	self.stationLabel:SizeToContents()
	self.stationLabel:Dock(TOP)
	self.stationLabel:DockMargin(0, 0, 0, 16)

	self.statusLabel = self.sidebar:Add("DLabel")
	self.statusLabel:SetFont("BlackwatchGenericFont10")
	self.statusLabel:SetTextColor(C.textMuted)
	self.statusLabel:SetText("STOVE STATUS")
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
		local cooking = self.entity:GetNetVar("cooking")

		if (active) then
			local pulse = cooking and (math.sin(CurTime() * 3) * 0.5 + 0.5) * 15 + 10 or 10
			draw.RoundedBox(8, -2, -2, w + 4, h + 4, Color(200, 195, 185, pulse))
		end

		draw.RoundedBox(8, 0, 0, w, h, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))
		draw.RoundedBox(8, 0, 0, w, h / 2, Color(45, 45, 45, active and 40 or 20))
		draw.RoundedBox(8, 0, 0, w, h, active and C.borderBright or C.border)
		draw.RoundedBox(8, 1, 1, w - 2, h - 2, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))

		local txt, clr
		if (cooking) then
			local remaining = math.max(0, cooking.finishTime - CurTime())
			local minutes = math.floor(remaining / 60)
			local seconds = math.floor(remaining % 60)
			txt = string.format("COOKING %02d:%02d", minutes, seconds)
			clr = C.accent
		else
			txt = active and "ACTIVE / IGNITED" or "INACTIVE / COLD"
			clr = active and C.accent or C.textMuted
		end
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.fuelLabel = self.sidebar:Add("DLabel")
	self.fuelLabel:SetFont("BlackwatchGenericFont10")
	self.fuelLabel:SetTextColor(C.textMuted)
	self.fuelLabel:SetText("GAS RESERVOIR")
	self.fuelLabel:SizeToContents()
	self.fuelLabel:Dock(TOP)
	self.fuelLabel:DockMargin(0, 0, 0, 6)

	self.fuelBar = self.sidebar:Add("Panel")
	self.fuelBar:Dock(TOP)
	self.fuelBar:SetTall(20)
	self.fuelBar:DockMargin(0, 0, 0, 24)
	self.fuelBar.Paint = function(_, w, h)
		if (!IsValid(self.entity)) then return end
		local propaneItem = self.entity:GetNetVar("propaneItem")

		draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
		draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgInput)

		if (propaneItem) then
			local fuel = propaneItem.fuel or 0
			local fillW = math.max(0, (fuel / 100) * (w - 4))
			if (fillW > 0) then
				local fillColor = fuel <= 20 and C.fuelLow or C.fuel
				draw.RoundedBox(4, 2, 2, fillW, h - 4, fillColor)
				draw.RoundedBox(4, 2, 2, fillW, (h - 4) / 2, C.fuelHi)
			end
			draw.SimpleText(string.format("%d%% PROPANE", fuel), "BlackwatchGenericFont8", w / 2, h / 2, fuel > 20 and C.textSecondary or C.fuelLow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		else
			draw.SimpleText("NO PROPANE INSTALLED", "BlackwatchGenericFont8", w / 2, h / 2, C.fuelLow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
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

		local txt = active and "TURN OFF STOVE" or "IGNITE BURNER"
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.toggleBtn.DoClick = function()
		if (IsValid(self.entity)) then
			net.Start("ixCookingStoveToggle")
				net.WriteEntity(self.entity)
			net.SendToServer()
		end
	end

	self.ejectBtn = self.sidebar:Add("DButton")
	self.ejectBtn:SetText("")
	self.ejectBtn:SetTall(40)
	self.ejectBtn:Dock(TOP)
	self.ejectBtn:DockMargin(0, 0, 0, 8)
	self.ejectBtn.Paint = function(this, w, h)
		if (!IsValid(self.entity)) then return end
		local propaneItem = self.entity:GetNetVar("propaneItem")
		local hasPropane = propaneItem != nil
		local hover = this:IsHovered() and hasPropane

		draw.RoundedBox(4, 0, 2, w, h - 2, C.shadowLight)
		local bg = !hasPropane and Color(20, 20, 20, 100) or (hover and C.bgButtonHover or C.bgButton)
		draw.RoundedBox(4, 0, 0, w, h, bg)
		draw.RoundedBox(4, 0, 0, w, h / 2, Color(50, 50, 50, hover and 50 or 30))
		local border = !hasPropane and C.borderDim or (hover and C.borderBright or C.borderMed)
		draw.RoundedBox(4, 0, 0, w, h, border)
		draw.RoundedBox(4, 1, 1, w - 2, h - 2, bg)
		surface.SetDrawColor(hasPropane and (hover and Color(180, 180, 180, 60) or Color(140, 140, 140, 40)) or Color(40, 40, 40, 20))
		surface.DrawRect(0, 4, 3, h - 8)

		draw.SimpleText("EJECT PROPANE", "BlackwatchGenericFont10", w / 2, h / 2, hasPropane and (hover and C.textBright or C.text) or C.textDark, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.ejectBtn.DoClick = function()
		if (!IsValid(self.entity)) then return end
		local propaneItem = self.entity:GetNetVar("propaneItem")
		if (!propaneItem) then
			LocalPlayer():Notify("There is no propane canister in this stove!")
			return
		end

		net.Start("ixCookingStoveEjectPropane")
			net.WriteEntity(self.entity)
		net.SendToServer()
	end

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

	-- Content
	self.content = self:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockPadding(16, 16, 16, 16)
	self.content.Paint = function(_, w, h)
		draw.RoundedBox(0, 0, 0, w, h, C.bgContent)
	end

	self.recipesLabel = self.content:Add("DLabel")
	self.recipesLabel:SetFont("BlackwatchTitleFont14")
	self.recipesLabel:SetTextColor(C.text)
	self.recipesLabel:SetText("AVAILABLE STOVE RECIPES")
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

	local stoveMethods = {
		{ id = nil, label = "ALL" },
		{ id = "oven", label = "OVEN" },
		{ id = "pot", label = "POT" },
		{ id = "frying_pan", label = "FRIED" },
		{ id = "raw", label = "RAW" }
	}

	for _, method in ipairs(stoveMethods) do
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
end

function PANEL:SetEntity(entity)
	self.entity = entity
end

function PANEL:Think()
	if (IsValid(self.entity) and self.entity:GetNetVar("cooking")) then
		self.statusIndicator:InvalidateLayout()
	end
end

function PANEL:OnRemove()
	ix.gui.stoveMenu = nil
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
		if (recipe.station != "stove" and recipe.station != "both") then continue end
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
		timeLbl:SetText(string.format("Cook Time: %d min", recipe.cookTime))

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
		cookBtn.Paint = function(this, w, h)
			local hover = this:IsHovered()

			if (!canCook) then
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
				LocalPlayer():Notify("You do not have all the required ingredients!")
				return
			end
			if (!IsValid(self.entity) or !self.entity:GetNetVar("active", false)) then
				LocalPlayer():Notify("The stove burner is not ignited!")
				return
			end
			if (self.entity:GetNetVar("cooking")) then
				LocalPlayer():Notify("Something is already cooking!")
				return
			end

			net.Start("ixCookingCookRecipe")
				net.WriteEntity(self.entity)
				net.WriteString(recipe.uniqueID)
			net.SendToServer()
		end

		-- Responsive layout
		card.PerformLayout = function(this, w, h)
			local pad = 12
			local iconY = math.max(14, (h - 68) / 2)

			iconBg:SetPos(pad, iconY)

			local leftX = pad + 68 + 14
			local rightPanelW = 320
			local rightX = w - rightPanelW - pad
			local contentW = rightX - leftX - 14

			nameLbl:SetPos(leftX, 14)
			nameLbl:SetWide(contentW)
			nameLbl:SetTall(18)

			descLbl:SetPos(leftX, 34)
			descLbl:SetSize(contentW, math.max(30, h - 108))

			timeLbl:SetPos(leftX, h - 30)
			timeLbl:SetWide(contentW)
			timeLbl:SetTall(14)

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

vgui.Register("ixCookingStoveMenu", PANEL, "EditablePanel")
