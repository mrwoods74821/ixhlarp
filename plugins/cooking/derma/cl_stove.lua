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
	self:SetSize(ScrW() * 0.75, ScrH() * 0.72)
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
		local title = IsValid(self.entity) and self.entity:GetClass() == "ix_gasoven" and "GAS OVEN" or "DIRTY OVEN"
		draw.SimpleText(title, "BlackwatchTitleFont16", 16, h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end

	-- Tab Container inside Header (aligned to the right)
	local tabContainer = self.header:Add("Panel")
	tabContainer:Dock(RIGHT)
	tabContainer:SetWide(300)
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
	self.statusLabel.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local isGas = self.entity:GetClass() == "ix_gasoven"
		local desired = isGas and "STATUS" or "STATUS"
		if (this:GetText() != desired) then
			this:SetText(desired)
			this:SizeToContents()
		end
	end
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
		local isGas = self.entity:GetClass() == "ix_gasoven"
		
		if (active) then
			local pulse = (math.sin(RealTime() * 3) * 0.5 + 0.5) * 15 + 10
			draw.RoundedBox(8, -2, -2, w + 4, h + 4, Color(200, 195, 185, pulse))
		end

		draw.RoundedBox(8, 0, 0, w, h, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))
		draw.RoundedBox(8, 0, 0, w, h / 2, Color(45, 45, 45, active and 40 or 20))
		draw.RoundedBox(8, 0, 0, w, h, active and C.borderBright or C.border)
		draw.RoundedBox(8, 1, 1, w - 2, h - 2, active and Color(25, 25, 25, 220) or Color(18, 18, 18, 200))

		local txt = active and (isGas and "RUNNING / HOT" or "RUNNING / HOT") or (isGas and "INACTIVE / COLD" or "INACTIVE / COLD")
		local clr = active and C.accent or C.textMuted
		draw.SimpleText(txt, "BlackwatchGenericFont10", w / 2, h / 2, clr, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end

	self.fuelLabel = self.sidebar:Add("DLabel")
	self.fuelLabel:SetFont("BlackwatchGenericFont10")
	self.fuelLabel:SetTextColor(C.textMuted)
	self.fuelLabel:SetText("GAS RESERVOIR")
	self.fuelLabel:SizeToContents()
	self.fuelLabel:Dock(TOP)
	self.fuelLabel:DockMargin(0, 0, 0, 6)
	self.fuelLabel.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local isGas = self.entity:GetClass() == "ix_gasoven"
		this:SetVisible(!isGas)
	end

	self.fuelBar = self.sidebar:Add("Panel")
	self.fuelBar:Dock(TOP)
	self.fuelBar:SetTall(20)
	self.fuelBar:DockMargin(0, 0, 0, 16)
	self.fuelBar.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local isGas = self.entity:GetClass() == "ix_gasoven"
		this:SetVisible(!isGas)
	end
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

	self.ejectBtn = self.sidebar:Add("DButton")
	self.ejectBtn:SetText("")
	self.ejectBtn:SetTall(40)
	self.ejectBtn:Dock(TOP)
	self.ejectBtn:DockMargin(0, 0, 0, 8)
	self.ejectBtn.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local isGas = self.entity:GetClass() == "ix_gasoven"
		this:SetVisible(!isGas)
	end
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
	self.ejectBtn.IsUnclickable = function()
		if (!IsValid(self.entity)) then return true end
		local propaneItem = self.entity:GetNetVar("propaneItem")
		return propaneItem == nil
	end
	self.ejectBtn.DoClick = function()
		if (!IsValid(self.entity)) then return end
		local propaneItem = self.entity:GetNetVar("propaneItem")
		if (!propaneItem) then
			return
		end

		net.Start("ixCookingStoveEjectPropane")
			net.WriteEntity(self.entity)
		net.SendToServer()
	end
	SetupButtonSounds(self.ejectBtn)

	-- Install Propane button (shown when no propane is installed)
	self.installPropaneBtn = self.sidebar:Add("DButton")
	self.installPropaneBtn:SetText("")
	self.installPropaneBtn:SetTall(40)
	self.installPropaneBtn:Dock(TOP)
	self.installPropaneBtn:DockMargin(0, 0, 0, 8)
	self.installPropaneBtn.Think = function(this)
		if (!IsValid(self.entity)) then return end
		local isGas = self.entity:GetClass() == "ix_gasoven"
		local propaneItem = self.entity:GetNetVar("propaneItem")
		this:SetVisible(!isGas and !propaneItem)
	end
	self.installPropaneBtn.Paint = function(this, w, h)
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
		draw.SimpleText("INSTALL PROPANE", "BlackwatchGenericFont10", w / 2, h / 2, hover and C.textBright or C.text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.installPropaneBtn.DoClick = function()
		if (!IsValid(self.entity)) then return end
		net.Start("ixCookingStoveInstallPropane")
			net.WriteEntity(self.entity)
		net.SendToServer()
		timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
	end
	SetupButtonSounds(self.installPropaneBtn)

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

	-- Content Main Panel
	self.content = self:Add("Panel")
	self.content:Dock(FILL)
	self.content:DockPadding(16, 16, 16, 16)
	self.content.Paint = function(_, w, h)
		draw.RoundedBox(0, 0, 0, w, h, C.bgContent)
	end

	-- Setup Active Tab Variable (restore from last session if available)
	self.activeTab = ix.gui.lastStoveTab or "recipes"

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

	CreateTabButton("OVEN", "oven")
	CreateTabButton("STOVE", "stove")
	CreateTabButton("RECIPES", "recipes")
end

function PANEL:SetEntity(entity)
	self.entity = entity
	self:BuildActiveTab()
end

function PANEL:Think()
	-- No-op or periodic sync
end

function PANEL:OnRemove()
	ix.gui.stoveMenu = nil
	ix.gui.lastStoveTab = self.activeTab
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

		local stoveMethods = {
			{ id = nil, label = "ALL" },
			{ id = "oven", label = "OVEN" },
			{ id = "pot", label = "POT" },
			{ id = "frying_pan", label = "FRIED" },
			{ id = "raw", label = "RAW" }
}

local DIAL = {}

function DIAL:Init()
	self:SetSize(80, 80)
	self.angle = 135
	self.value = 20
	self.minVal = 20
	self.maxVal = 250
	self.isDiscrete = false
	self.locked = false
	self.dragging = false
end

function DIAL:SetMinMax(min, max)
	self.minVal = min
	self.maxVal = max
end

function DIAL:SetValue(val)
	self.value = val
	if (self.isDiscrete) then
		local angles = {135, -135, -45, 45}
		self.angle = angles[(val or 0) + 1] or 135
	else
		local pct = math.TimeFraction(self.minVal, self.maxVal, val)
		local normAngle = pct * 1.5 * math.pi
		local angleRad = normAngle + (3 * math.pi / 4)
		self.angle = math.deg(angleRad)
	end
end

function DIAL:SetDiscrete(isDiscrete)
	self.isDiscrete = isDiscrete
end

function DIAL:SetLocked(locked)
	self.locked = locked
end

function DIAL:UpdateValueFromMouse()
	if (self.locked) then return end

	local mx, my = self:CursorPos()
	local w, h = self:GetWide(), self:GetTall()
	local cx, cy = w / 2, h / 2
	local dx, dy = mx - cx, my - cy

	if (self.isDiscrete) then
		local val = 0
		if (dx < 0) then
			if (dy >= 0) then val = 0 else val = 1 end
		else
			if (dy < 0) then val = 2 else val = 3 end
		end

		if (self.value != val) then
			self.value = val
			local angles = {135, -135, -45, 45}
			self.angle = angles[val + 1]
			LocalPlayer():EmitSound("ambient/machines/keyboard5_clicks.wav", 45, 100 + val * 5)
			if (self.OnValueChanged) then
				self:OnValueChanged(val)
			end
		end
	else
		local angleRad = math.atan2(dy, dx)
		local normAngle = angleRad - (3 * math.pi / 4)
		if (normAngle < 0) then normAngle = normAngle + 2 * math.pi end
		
		local pct = math.Clamp(normAngle / (1.5 * math.pi), 0, 1)
		local val = math.Round(self.minVal + pct * (self.maxVal - self.minVal))

		val = math.Round(val / 10) * 10
		val = math.Clamp(val, self.minVal, self.maxVal)

		if (self.value != val) then
			self.value = val
			self.angle = math.deg(angleRad)
			if (self.OnValueChanged) then
				self:OnValueChanged(val)
			end
			if (!self.nextTick or RealTime() > self.nextTick) then
				LocalPlayer():EmitSound("ambient/machines/keyboard5_clicks.wav", 40, 110)
				self.nextTick = RealTime() + 0.05
			end
		end
	end
end

function DIAL:Think()
	if (self.dragging) then
		self:UpdateValueFromMouse()
	end
end

function DIAL:OnCursorEntered()
	if (self.locked or self.dragging) then return end
	if (RealTime() < (self.nextHoverSoundTime or 0)) then return end

	self.nextHoverSoundTime = RealTime() + 0.5
	surface.PlaySound("helix/ui/rollover.wav")
end

function DIAL:OnMousePressed(mouseCode)
	if (mouseCode == MOUSE_LEFT and !self.locked) then
		self.dragging = true
		self:MouseCapture(true)
		surface.PlaySound("helix/ui/press.wav")
		self:UpdateValueFromMouse()
	end
end

function DIAL:OnMouseReleased(mouseCode)
	if (mouseCode == MOUSE_LEFT) then
		self.dragging = false
		self:MouseCapture(false)
		if (self.OnValueChanged) then
			self:OnValueChanged(self.value)
		end
	end
end

local function DrawProceduralCircle(cx, cy, r, color)
	local segments = 32
	local poly = {}
	for i = 0, segments do
		local a = math.rad(i * (360 / segments))
		poly[i + 1] = {
			x = cx + math.cos(a) * r,
			y = cy + math.sin(a) * r
		}
	end
	draw.NoTexture()
	surface.SetDrawColor(color)
	surface.DrawPoly(poly)
end

function DIAL:Paint(w, h)
	local cx, cy = w / 2, h / 2
	local rOuter = math.min(w, h) / 2 - (self.isDiscrete and 16 or 18)
	local rInner = rOuter - 5

	surface.SetDrawColor(self.locked and C.borderDim or C.borderMed)
	for i = 0, 360, 5 do
		if (i > 45 and i < 135) then continue end
		local rad = math.rad(i)
		surface.DrawRect(cx + math.cos(rad) * rOuter - 1, cy + math.sin(rad) * rOuter - 1, 2, 2)
	end

	if (self.isDiscrete) then
		local labels = {"OFF", "LOW", "MED", "HIGH"}
		local angles = {135, -135, -45, 45}
		for idx, a in ipairs(angles) do
			local rad = math.rad(a)
			local tx1 = cx + math.cos(rad) * rOuter
			local ty1 = cy + math.sin(rad) * rOuter
			local tx2 = cx + math.cos(rad) * (rOuter + 3)
			local ty2 = cy + math.sin(rad) * (rOuter + 3)

			surface.SetDrawColor(self.locked and C.borderDim or (self.value == (idx - 1) and C.accent or C.borderMed))
			surface.DrawLine(tx1, ty1, tx2, ty2)

			local lx = cx + math.cos(rad) * (rOuter + 10)
			local ly = cy + math.sin(rad) * (rOuter + 10)
			local col = self.locked and C.textDark or (self.value == (idx - 1) and C.accent or C.textMuted)
			draw.SimpleText(labels[idx], "BlackwatchGenericFont6", lx, ly, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	else
		local ticks = {20, 50, 100, 150, 200, 250}
		for _, temp in ipairs(ticks) do
			local pct = math.TimeFraction(self.minVal, self.maxVal, temp)
			local normAngle = pct * 1.5 * math.pi
			local angleRad = normAngle + (3 * math.pi / 4)

			local tx1 = cx + math.cos(angleRad) * rOuter
			local ty1 = cy + math.sin(angleRad) * rOuter
			local tx2 = cx + math.cos(angleRad) * (rOuter + 3)
			local ty2 = cy + math.sin(angleRad) * (rOuter + 3)

			surface.SetDrawColor(self.locked and C.borderDim or C.borderMed)
			surface.DrawLine(tx1, ty1, tx2, ty2)

			local lx = cx + math.cos(angleRad) * (rOuter + 10)
			local ly = cy + math.sin(angleRad) * (rOuter + 10)
			local col = self.locked and C.textDark or C.textMuted
			draw.SimpleText(tostring(temp), "BlackwatchGenericFont6", lx, ly, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end

	local knobColor = self.locked and Color(15, 15, 15, 200) or C.bgButton
	if (self.dragging) then knobColor = C.bgButtonActive end
	DrawProceduralCircle(cx, cy, rInner, knobColor)

	surface.SetDrawColor(self.locked and C.borderDim or (self.dragging and C.borderBright or C.borderMed))
	local steps = 24
	for i = 0, steps do
		local a1 = math.rad(i * (360 / steps))
		local a2 = math.rad((i + 1) * (360 / steps))
		surface.DrawLine(cx + math.cos(a1) * rInner, cy + math.sin(a1) * rInner, cx + math.cos(a2) * rInner, cy + math.sin(a2) * rInner)
	end

	local ptrRad = math.rad(self.angle)
	local px1 = cx + math.cos(ptrRad) * (rInner - 10)
	local py1 = cy + math.sin(ptrRad) * (rInner - 10)
	local px2 = cx + math.cos(ptrRad) * (rInner - 2)
	local py2 = cy + math.sin(ptrRad) * (rInner - 2)

	surface.SetDrawColor(self.locked and C.textDark or C.accent)
	surface.DrawLine(px1, py1, px2, py2)
	DrawProceduralCircle(px2, py2, 2, self.locked and C.textDark or C.accent)
end

vgui.Register("ixCookingStoveDial", DIAL, "Panel")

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
	elseif (self.activeTab == "stove") then
		-- ----------------------------------------------------
		-- STOVE DASHBOARD
		-- ----------------------------------------------------
		local propaneItem = self.entity:GetNetVar("propaneItem")
		local hasPropane = propaneItem != nil
		local isGasOven = self.entity:GetClass() == "ix_gasoven"

		-- Lockout banner if propane is missing (skip for gas oven)
		if (!hasPropane and !isGasOven) then
			local banner = self.content:Add("Panel")
			banner:Dock(TOP)
			banner:SetTall(32)
			banner:DockMargin(0, 0, 0, 12)
			banner.Paint = function(_, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(80, 20, 20, 220))
				draw.RoundedBox(4, 0, 0, w, h, Color(200, 60, 60, 100))
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(40, 10, 10, 220))
				draw.SimpleText("INSTALL PROPANE CANISTER TO LIGHT DIALS", "BlackwatchTitleFont8", w / 2, h / 2, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		self.stoveLabel = self.content:Add("DLabel")
		self.stoveLabel:SetFont("BlackwatchTitleFont14")
		self.stoveLabel:SetTextColor(C.text)
		self.stoveLabel:SetText("STOVE BURNERS")
		self.stoveLabel:SizeToContents()
		self.stoveLabel:Dock(TOP)
		self.stoveLabel:DockMargin(0, 0, 0, 16)

		self.burnerGrid = self.content:Add("DIconLayout")
		self.burnerGrid:Dock(FILL)
		self.burnerGrid:SetSpaceX(14)
		self.burnerGrid:SetSpaceY(14)

		local burnerTemps = self.entity:GetNetVar("burnerTemps", {20, 20, 20, 20})
		local burnerTargets = self.entity:GetNetVar("burnerTargets", {20, 20, 20, 20})
		local slots = self.entity:GetNetVar("slots", {})

		local gridW = (self:GetWide() - 260 - 48 - 14) / 2

		for i = 1, 4 do
			local burnerID = i
			local burner = self.burnerGrid:Add("Panel")
			burner:SetSize(gridW, 190)
			burner.Paint = function(_, w, h)
				draw.RoundedBox(6, 0, 0, w, h, C.bgCard)
				draw.RoundedBox(6, 0, 0, w, h, C.border)
				draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bgCard)
				
				local target = burnerTargets[burnerID] or 20
				if (target > 20) then
					surface.SetDrawColor(240, 100, 30, 40)
					surface.DrawRect(0, 6, 3, h - 12)
				end
			end

			local title = burner:Add("DLabel")
			title:SetFont("BlackwatchTitleFont10")
			title:SetTextColor(C.accent)
			title:SetText(string.format("BURNER %d", i))
			title:SizeToContents()
			title:SetPos(12, 10)

			-- Temp status bar
			local tempBar = burner:Add("Panel")
			tempBar:SetSize(gridW - 24, 18)
			tempBar:SetPos(12, 32)
			tempBar.Paint = function(_, w, h)
				local cur = burnerTemps[burnerID] or 20
				local tar = burnerTargets[burnerID] or 20

				draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
				draw.RoundedBox(4, 0, 0, w, h, C.borderDim)
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, C.bgInput)

				local fillW = math.max(0, (cur / 250) * (w - 4))
				if (fillW > 0) then
					local r = math.Clamp((cur - 40) * 1.5, 50, 220)
					local g = math.Clamp(150 - (cur - 100), 50, 150)
					local b = math.Clamp(255 - cur, 50, 255)
					draw.RoundedBox(4, 2, 2, fillW, h - 4, Color(r, g, b, 180))
				end

				local labels = {"OFF", "LOW", "MED", "HIGH"}
				local burnerSettings = self.entity:GetNetVar("burnerSettings", {0, 0, 0, 0})
				local currentSetting = burnerSettings[burnerID] or 0
				local settingStr = labels[currentSetting + 1] or "OFF"
				draw.SimpleText(string.format("%d°C / Dial: %s (%d°C)", cur, settingStr, tar), "BlackwatchGenericFont8", w / 2, h / 2, C.textBright, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end

			-- Burner satisfying dial setting
			local burnerSettings = self.entity:GetNetVar("burnerSettings", {0, 0, 0, 0})
			local currentSetting = burnerSettings[i] or 0

			local dial = burner:Add("ixCookingStoveDial")
			dial:SetSize(84, 84)
			dial:SetPos(16, 56)
			dial:SetDiscrete(true)
			dial:SetValue(currentSetting)
			dial:SetLocked(!hasPropane and !isGasOven)
			dial.OnValueChanged = function(s, val)
				net.Start("ixCookingStoveSetBurnerTarget")
					net.WriteEntity(self.entity)
					net.WriteUInt(burnerID, 3)
					net.WriteUInt(val, 3)
				net.SendToServer()
			end

			-- Tool Attachment
			local toolBtn = burner:Add("DButton")
			toolBtn:SetSize(gridW - 131, 28)
			toolBtn:SetPos(115, 76)
			toolBtn:SetText("")
			toolBtn.Paint = function(this, w, h)
				local hover = this:IsHovered()
				local slot = slots[burnerID]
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
			toolBtn.DoClick = function()
				local slot = slots[burnerID]
				local toolID = slot and slot.tool
				if (toolID) then
					net.Start("ixCookingStoveSlotTool")
						net.WriteEntity(self.entity)
						net.WriteUInt(burnerID, 4)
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

						local curPots = 0
						local curFryingPans = 0
						for k = 1, 4 do
							local s = slots[k]
							if (s and s.tool) then
								if (s.tool == "cooking_pot") then
									curPots = curPots + 1
								elseif (s.tool == "frying_pan") then
									curFryingPans = curFryingPans + 1
								end
							end
						end

						for uid, name in pairs(found) do
							hasAny = true
							local opt = menu:AddOption(name, function()
								net.Start("ixCookingStoveSlotTool")
									net.WriteEntity(self.entity)
									net.WriteUInt(burnerID, 4)
									net.WriteString("insert")
									net.WriteString(uid)
								net.SendToServer()
									timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
							end)

							if (burnerID >= 1 and burnerID <= 4) then
								if (uid == "cooking_pot" and (curPots >= 1 or curFryingPans > 2)) then
									opt:SetDisabled(true)
								elseif (uid == "frying_pan" and curPots >= 1 and curFryingPans >= 2) then
									opt:SetDisabled(true)
								end
							end
						end
					end

					if (!hasAny) then
						menu:AddOption("No stove cookware in inventory!", function() end):SetDisabled(true)
					end

					menu:Open()
				end
			end
			SetupButtonSounds(toolBtn)

			-- Handle Cooking Slots Info
			local slot = slots[i]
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
					local progLabel = burner:Add("DLabel")
					progLabel:SetFont("BlackwatchGenericFont8")
					progLabel:SetTextColor(C.textSecondary)
					progLabel:SetText(recipe.name:upper() .. " - " .. math.Round(slot.progress or 0) .. "%")
					progLabel:SizeToContents()
					progLabel:SetPos(115, 112)

					local perfectionLabel = burner:Add("DLabel")
					perfectionLabel:SetFont("BlackwatchGenericFont8")
					perfectionLabel:SetTextColor(Color(120, 200, 255))
					perfectionLabel:SetText("Quality: " .. math.Round(slot.perfection or 100) .. "%")
					perfectionLabel:SizeToContents()
					perfectionLabel:SetPos(115, 96)

					local progressH = burner:Add("Panel")
					progressH:SetSize(gridW - 131, 14)
					progressH:SetPos(115, 128)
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

					-- Dynamic spatula operational click button
					if (slot.actionType) then
						local actBtn = burner:Add("DButton")
						actBtn:SetSize(gridW - 200, 24)
						actBtn:SetPos(115, 148)
						actBtn:SetText("")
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

						local takeOut = burner:Add("DButton")
						takeOut:SetSize(60, 24)
						takeOut:SetPos(gridW - 72, 148)
						takeOut:SetText("")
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
						local takeOut = burner:Add("DButton")
						takeOut:SetSize(gridW - 131, 24)
						takeOut:SetPos(115, 148)
						takeOut:SetText("")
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
					-- Cookware is installed, but no recipe is cooking. Show oil status/preparation button!
					local oilBtn = burner:Add("DButton")
					oilBtn:SetSize(gridW - 131, 24)
					oilBtn:SetPos(115, 110)
					oilBtn:SetText("")

					local hasOil = slot.hasOil or false
					if (hasOil) then
						oilBtn.IsUnclickable = function() return true end
					end

					oilBtn.Paint = function(this, w, h)
						local hover = this:IsHovered()
						if (hasOil) then
							-- Beautiful prepped gold/olive style
							draw.RoundedBox(4, 0, 0, w, h, Color(40, 50, 20, 220))
							draw.RoundedBox(4, 0, 0, w, h, Color(180, 160, 50, 100))
							draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(20, 25, 10, 220))
							draw.SimpleText("OIL: PREPPED", "BlackwatchGenericFont8", w / 2, h / 2, Color(220, 200, 80), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						else
							-- Normal button style
							local bg = hover and C.bgButtonHover or C.bgButton
							draw.RoundedBox(4, 0, 0, w, h, bg)
							draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
							draw.SimpleText("PREP WITH OIL", "BlackwatchGenericFont8", w / 2, h / 2, C.textSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
				end
				oilBtn.DoClick = function()
					if (hasOil) then
						return
					end

					net.Start("ixCookingStoveAddOil")
						net.WriteEntity(self.entity)
						net.WriteUInt(burnerID, 4)
					net.SendToServer()
					timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
				end
				SetupButtonSounds(oilBtn)
			else
				local empty = burner:Add("DLabel")
				empty:SetFont("BlackwatchGenericFont10")
				empty:SetTextColor(C.textMuted)
				empty:SetText("BURNER EMPTY")
				empty:SetSize(gridW - 131, 24)
				empty:SetPos(115, 110)
				empty:SetContentAlignment(5)
			end
			end
		end

		-- Auto dashboard refresh
		local refreshTimerName = "ixCookingStoveDashboardRefresh_" .. tostring(self)
		timer.Create(refreshTimerName, 1, 0, function()
			if (IsValid(self) and self.activeTab == "stove") then
				self:BuildActiveTab()
			else
				timer.Remove(refreshTimerName)
			end
		end)
	elseif (self.activeTab == "oven") then
		-- ----------------------------------------------------
		-- OVEN DASHBOARD
		-- ----------------------------------------------------
		local propaneItem = self.entity:GetNetVar("propaneItem")
		local hasPropane = propaneItem != nil
		local isGasOven = self.entity:GetClass() == "ix_gasoven"

		-- Lockout banner if propane is missing (skip for gas oven)
		if (!hasPropane and !isGasOven) then
			local banner = self.content:Add("Panel")
			banner:Dock(TOP)
			banner:SetTall(32)
			banner:DockMargin(0, 0, 0, 12)
			banner.Paint = function(_, w, h)
				draw.RoundedBox(4, 0, 0, w, h, Color(80, 20, 20, 220))
				draw.RoundedBox(4, 0, 0, w, h, Color(200, 60, 60, 100))
				draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(40, 10, 10, 220))
				draw.SimpleText("INSTALL PROPANE CANISTER TO LIGHT DIALS", "BlackwatchTitleFont8", w / 2, h / 2, Color(255, 150, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
			end
		end

		self.ovenLabel = self.content:Add("DLabel")
		self.ovenLabel:SetFont("BlackwatchTitleFont14")
		self.ovenLabel:SetTextColor(C.text)
		self.ovenLabel:SetText("OVEN CAVITY")
		self.ovenLabel:SizeToContents()
		self.ovenLabel:Dock(TOP)
		self.ovenLabel:DockMargin(0, 0, 0, 12)

		local ovenTemp = self.entity:GetNetVar("ovenTemp", 20)
		local ovenTarget = self.entity:GetNetVar("ovenTarget", 20)
		local slots = self.entity:GetNetVar("slots", {})

		local bIsBaking = false
		for idx = 5, 8 do
			if (slots[idx] and slots[idx].recipeID) then
				bIsBaking = true
				break
			end
		end

		-- Satisfying single Oven Dial and status board
		local ctrlPanel = self.content:Add("Panel")
		ctrlPanel:Dock(TOP)
		ctrlPanel:SetTall(124)
		ctrlPanel:DockMargin(0, 0, 0, 16)
		ctrlPanel.Paint = function(this, w, h)
			draw.RoundedBox(6, 0, 0, w, h, C.bgInput)
			draw.RoundedBox(6, 0, 0, w, h, C.borderMed)
			draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bgInput)
			
			-- Left status readout
			draw.SimpleText("CAVITY TEMP", "BlackwatchGenericFont10", 24, h / 2 - 10, C.textSecondary, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
			draw.SimpleText(string.format("%d°C", ovenTemp), "BlackwatchTitleFont16", 24, h / 2 + 12, C.accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

			-- Right status readout
			draw.SimpleText("TARGET DIAL SETTING", "BlackwatchGenericFont10", w - 24, h / 2 - 10, C.textSecondary, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
			local rStr = string.format("%d°C", ovenTarget)
			if (bIsBaking) then
				rStr = "[DIAL LOCKED]"
			elseif (!hasPropane and !isGasOven) then
				rStr = "[NO PROPANE]"
			end
			draw.SimpleText(rStr, "BlackwatchTitleFont16", w - 24, h / 2 + 12, bIsBaking and Color(220, 100, 100) or C.textBright, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end

		-- Center Oven dial
		local gridW = (self:GetWide() - 260 - 48 - 14) / 2
		local contentWidth = gridW * 2 + 14

		local dial = ctrlPanel:Add("ixCookingStoveDial")
		dial:SetSize(100, 100)
		dial:SetPos((contentWidth - 100) / 2, 12)
		dial:SetMinMax(20, 250)
		dial:SetValue(ovenTarget)
		dial:SetLocked(bIsBaking or (!hasPropane and !isGasOven))
		dial.OnValueChanged = function(s, val)
			net.Start("ixCookingStoveSetOvenTarget")
				net.WriteEntity(self.entity)
				net.WriteUInt(val, 9)
			net.SendToServer()
		end

		-- Cavity slots (5 to 8)
		self.ovenGrid = self.content:Add("DIconLayout")
		self.ovenGrid:Dock(FILL)
		self.ovenGrid:SetSpaceX(14)
		self.ovenGrid:SetSpaceY(14)

		local slots = self.entity:GetNetVar("slots", {})
		local gridW = (self:GetWide() - 260 - 48 - 14) / 2

		for i = 5, 8 do
			local ovenSlotID = i
			local slotIndex = i - 4
			local ovenSlot = self.ovenGrid:Add("Panel")
			ovenSlot:SetSize(gridW, 140)
			ovenSlot.Paint = function(_, w, h)
				draw.RoundedBox(6, 0, 0, w, h, C.bgCard)
				draw.RoundedBox(6, 0, 0, w, h, C.border)
				draw.RoundedBox(6, 1, 1, w - 2, h - 2, C.bgCard)
			end

			local title = ovenSlot:Add("DLabel")
			title:SetFont("BlackwatchTitleFont10")
			title:SetTextColor(C.accent)
			title:SetText(string.format("CAVITY SLOT %d", slotIndex))
			title:SizeToContents()
			title:SetPos(12, 10)

			-- Tool Slot
			local toolBtn = ovenSlot:Add("DButton")
			toolBtn:SetSize(140, 20)
			toolBtn:SetPos(12, 32)
			toolBtn:SetText("")
			toolBtn.Paint = function(this, w, h)
				local hover = this:IsHovered()
				local slot = slots[ovenSlotID]
				local toolID = slot and slot.tool

				draw.RoundedBox(4, 0, 0, w, h, hover and C.bgButtonHover or C.bgButton)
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
			toolBtn.DoClick = function()
				local slot = slots[ovenSlotID]
				local toolID = slot and slot.tool
				if (toolID) then
					net.Start("ixCookingStoveSlotTool")
						net.WriteEntity(self.entity)
						net.WriteUInt(ovenSlotID, 4)
						net.WriteString("eject")
					net.SendToServer()
					timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
				else
					local menu = DermaMenu()
					local hasAny = false

					if (inv) then
						local found = {}
						for _, item in pairs(inv:GetItems()) do
							if (item.uniqueID == "flat_top_pan") then
								found[item.uniqueID] = item.name
							end
						end

						for uid, name in pairs(found) do
							hasAny = true
							menu:AddOption(name, function()
								net.Start("ixCookingStoveSlotTool")
									net.WriteEntity(self.entity)
									net.WriteUInt(ovenSlotID, 4)
									net.WriteString("insert")
									net.WriteString(uid)
								net.SendToServer()
								timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
							end)
						end
					end

					if (!hasAny) then
						menu:AddOption("No oven cookware in inventory!", function() end):SetDisabled(true)
					end

					menu:Open()
				end
			end
			SetupButtonSounds(toolBtn)

			local div = ovenSlot:Add("Panel")
			div:SetSize(gridW - 24, 1)
			div:SetPos(12, 60)
			div.Paint = function(_, w, h)
				surface.SetDrawColor(C.borderDim)
				surface.DrawRect(0, 0, w, h)
			end

			-- Slots status
			local slot = slots[i]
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
					local progLabel = ovenSlot:Add("DLabel")
					progLabel:SetFont("BlackwatchGenericFont8")
					progLabel:SetTextColor(C.textSecondary)
					progLabel:SetText(recipe.name:upper() .. " - " .. math.Round(slot.progress or 0) .. "%")
					progLabel:SizeToContents()
					progLabel:SetPos(12, 68)

					local progressH = ovenSlot:Add("Panel")
					progressH:SetSize(gridW - 24, 12)
					progressH:SetPos(12, 84)
					progressH.Paint = function(_, w, h)
						local progress = slot.progress or 0
						draw.RoundedBox(4, 0, 0, w, h, C.bgInput)
						
						local fillW = math.max(0, (progress / 200) * (w - 4))
						if (fillW > 0) then
							local col = Color(150, 150, 220)
							local stateText = "UNDER"
							if (progress >= 65 and progress <= 95) then
								col = Color(80, 220, 80)
								stateText = "PERFECT!"
							elseif (progress > 95 and progress <= 130) then
								col = Color(220, 120, 50)
								stateText = "OVER"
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

					-- Active basting / Take out
					if (slot.actionType) then
						local actBtn = ovenSlot:Add("DButton")
						actBtn:SetSize(gridW - 140, 20)
						actBtn:SetPos(12, 102)
						actBtn:SetText("")
						actBtn.Paint = function(this, w, h)
							local flash = math.abs(math.sin(RealTime() * 8)) * 40
							draw.RoundedBox(4, 0, 0, w, h, Color(240, 100 + flash, 30))
							draw.SimpleText(slot.actionType:upper() .. " NOW!", "BlackwatchTitleFont8", w / 2, h / 2, C.textBright, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
						local ovenSlotID = i
						actBtn.DoClick = function()
							net.Start("ixCookingStoveActiveAction")
								net.WriteEntity(self.entity)
								net.WriteUInt(ovenSlotID, 4)
							net.SendToServer()
							timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(actBtn)

						local takeOut = ovenSlot:Add("DButton")
						takeOut:SetSize(100, 20)
						takeOut:SetPos(gridW - 112, 102)
						takeOut:SetText("")
						takeOut.Paint = function(this, w, h)
							local hover = this:IsHovered()
							draw.RoundedBox(4, 0, 0, w, h, hover and C.bgButtonHover or C.bgButton)
							draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
							draw.SimpleText("RETRIEVE", "BlackwatchGenericFont8", w / 2, h / 2, C.textSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
						local ovenRetrieveSlotID = i
						takeOut.DoClick = function()
							net.Start("ixCookingStoveRetrieveSlot")
								net.WriteEntity(self.entity)
								net.WriteUInt(ovenRetrieveSlotID, 4)
							net.SendToServer()
							timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(takeOut)
					else
						local takeOut = ovenSlot:Add("DButton")
						takeOut:SetSize(gridW - 24, 20)
						takeOut:SetPos(12, 102)
						takeOut:SetText("")
						takeOut.Paint = function(this, w, h)
							local hover = this:IsHovered()
							draw.RoundedBox(4, 0, 0, w, h, hover and C.bgButtonHover or C.bgButton)
							draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
							draw.SimpleText("TAKE OUT FOOD", "BlackwatchGenericFont8", w / 2, h / 2, C.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
						local ovenRetrieveSlotID = i
						takeOut.DoClick = function()
							net.Start("ixCookingStoveRetrieveSlot")
								net.WriteEntity(self.entity)
								net.WriteUInt(ovenRetrieveSlotID, 4)
							net.SendToServer()
							timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
						end
						SetupButtonSounds(takeOut)
					end

					-- Perfection state
					local perfectionLabel = ovenSlot:Add("DLabel")
					perfectionLabel:SetFont("BlackwatchGenericFont8")
					perfectionLabel:SetTextColor(Color(120, 200, 255))
					perfectionLabel:SetText("Quality: " .. math.Round(slot.perfection or 100) .. "%")
					perfectionLabel:SizeToContents()
					perfectionLabel:SetPos(gridW - perfectionLabel:GetWide() - 12, 10)
				end
			else
				if (slot and slot.tool) then
					-- Cookware is installed, but no recipe is cooking. Show oil status/preparation button!
					local oilBtn = ovenSlot:Add("DButton")
					oilBtn:SetSize(gridW - 24, 20)
					oilBtn:SetPos(12, 84)
					oilBtn:SetText("")

					local hasOil = slot.hasOil or false
					if (hasOil) then
						oilBtn.IsUnclickable = function() return true end
					end

					oilBtn.Paint = function(this, w, h)
						local hover = this:IsHovered()
						if (hasOil) then
							-- Beautiful prepped gold/olive style
							draw.RoundedBox(4, 0, 0, w, h, Color(40, 50, 20, 220))
							draw.RoundedBox(4, 0, 0, w, h, Color(180, 160, 50, 100))
							draw.RoundedBox(4, 1, 1, w - 2, h - 2, Color(20, 25, 10, 220))
							draw.SimpleText("OIL: PREPPED", "BlackwatchGenericFont8", w / 2, h / 2, Color(220, 200, 80), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						else
							-- Normal button style
							local bg = hover and C.bgButtonHover or C.bgButton
							draw.RoundedBox(4, 0, 0, w, h, bg)
							draw.RoundedBox(4, 0, 0, w, h, C.borderMed)
							draw.SimpleText("PREP WITH OIL", "BlackwatchGenericFont8", w / 2, h / 2, C.textSecondary, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						end
					end
					oilBtn.DoClick = function()
						if (hasOil) then
							return
						end

						net.Start("ixCookingStoveAddOil")
							net.WriteEntity(self.entity)
							net.WriteUInt(ovenSlotID, 4)
						net.SendToServer()
						timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
					end
					SetupButtonSounds(oilBtn)
				else
					local empty = ovenSlot:Add("DLabel")
					empty:SetFont("BlackwatchGenericFont10")
					empty:SetTextColor(C.textMuted)
					empty:SetText("SLOT EMPTY")
					empty:SetSize(gridW - 24, 24)
					empty:SetPos(12, 84)
					empty:SetContentAlignment(5)
				end
			end
		end

		-- Auto dashboard refresh
		local refreshTimerName = "ixCookingStoveDashboardRefresh_" .. tostring(self)
		timer.Create(refreshTimerName, 1, 0, function()
			if (IsValid(self) and self.activeTab == "oven") then
				self:BuildActiveTab()
			else
				timer.Remove(refreshTimerName)
			end
		end)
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
		spawnIcon:SetMouseInputEnabled(false)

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
		timeLbl:SetText(string.format("Optimal Cook Time: %d min | Optimal Temp: %d°C%s", recipe.cookTime, PLUGIN:GetRecipeOptimalTemp(recipe), recipe.requiresOil and " | Recommends Oil" or ""))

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
		if (!canCook) then
			cookBtn.IsUnclickable = function() return true end
		end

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
				return
			end
			if (!IsValid(self.entity)) then return end

			local menu = DermaMenu()
			local slots = self.entity:GetNetVar("slots", {})
			local bIsOven = (recipe.method == "oven")

			if (bIsOven) then
				for i = 5, 8 do
					local slotID = i
					local slotIndex = i - 4
					local slot = slots[i]
					local name = "Oven Cavity Slot " .. slotIndex
					if (slot and slot.recipeID) then
						name = name .. " (BUSY)"
					elseif (slot and !slot.tool) then
						name = name .. " (NO COOKWARE)"
					elseif (recipe.requiresOil and slot) then
						if (slot.hasOil) then
							name = name .. " (Oil Prepped)"
						else
							name = name .. " (No Oil - Recommends Oil)"
						end
					end

					local option = menu:AddOption(name, function()
						net.Start("ixCookingStoveCookInSlot")
							net.WriteEntity(self.entity)
							net.WriteUInt(slotID, 4)
							net.WriteString(recipe.uniqueID)
						net.SendToServer()
						timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
					end)
					if (slot and slot.recipeID) then
						option:SetDisabled(true)
					elseif (slot and !slot.tool) then
						option:SetDisabled(true)
					end
				end
			else
				for i = 1, 4 do
					local slotID = i
					local slot = slots[i]
					local name = "Stove Burner " .. i
					if (slot and slot.recipeID) then
						name = name .. " (BUSY)"
					elseif (slot and !slot.tool) then
						name = name .. " (NO COOKWARE)"
					elseif (recipe.requiresOil and slot) then
						if (slot.hasOil) then
							name = name .. " (Oil Prepped)"
						else
							name = name .. " (No Oil - Recommends Oil)"
						end
					end

					local option = menu:AddOption(name, function()
						net.Start("ixCookingStoveCookInSlot")
							net.WriteEntity(self.entity)
							net.WriteUInt(slotID, 4)
							net.WriteString(recipe.uniqueID)
						net.SendToServer()
						timer.Simple(0.2, function() if (IsValid(self)) then self:BuildActiveTab() end end)
					end)
					if (slot and slot.recipeID) then
						option:SetDisabled(true)
					elseif (slot and !slot.tool) then
						option:SetDisabled(true)
					end
				end
			end

		menu:Open()
	end
	-- COOK button intentionally has no sound per design

	-- Responsive PerformLayout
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

	-- Subtle scanline texture overlay
	surface.SetDrawColor(255, 255, 255, 2)
	for i = 0, h, 3 do
		surface.DrawLine(0, i, w, i)
	end
end

vgui.Register("ixCookingStoveMenu", PANEL, "EditablePanel")