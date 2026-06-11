
local panelMap = {
	[ix.type.bool] = "ixSettingsRowBool",
	[ix.type.array] = "ixSettingsRowArray",
	[ix.type.string] = "ixSettingsRowString",
	[ix.type.number] = "ixSettingsRowNumber",
	[ix.type.color] = "ixSettingsRowColor"
}

local COLOR_PANEL = Color(24, 28, 34, 245)
local COLOR_BORDER = Color(60, 68, 80, 120)
local COLOR_TEXT = Color(226, 230, 234)
local COLOR_TEXT_DIM = Color(140, 150, 165)
local COLOR_ACCENT = Color(80, 140, 220)
local COLOR_FILL_SOFT = Color(80, 140, 220, 110)
local COLOR_FILL = Color(80, 140, 220, 230)
local COLOR_SLIDER_BG = Color(18, 22, 28, 220)

local toggleSound = "ui/buttonclickrelease.wav"

local function DrawRowPanel(x, y, w, h, accent)
	surface.SetDrawColor(COLOR_PANEL)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(COLOR_BORDER)
	surface.DrawOutlinedRect(x, y, w, h, 1)

	if (accent) then
		surface.SetDrawColor(ColorAlpha(COLOR_ACCENT, 60))
		surface.DrawRect(x, y, 2, h)
	end
end

local function EmitChange(pitch)
	LocalPlayer():EmitSound(toggleSound, 70, pitch or 100, 0.6)
end

local function EmitNumberStep()
	LocalPlayer():EmitSound("ui/buttonclick.wav", 70, 100, 0.7)
end

local function EmitNumberEnd()
	LocalPlayer():EmitSound("ui/buttonclickrelease.wav", 70, 100, 0.7)
end

-- color setting
local PANEL = {}

AccessorFunc(PANEL, "padding", "Padding", FORCE_NUMBER)

function PANEL:Init()
	self.color = table.Copy(color_white)
	self.padding = 4

	self.panel = self:Add("Panel")
	self.panel:SetCursor("hand")
	self.panel:SetMouseInputEnabled(true)
	self.panel:Dock(RIGHT)
	self.panel.Paint = function(panel, width, height)
		local padding = self.padding

		DrawRowPanel(0, 0, width, height, false)

		surface.SetDrawColor(self.color)
		surface.DrawRect(padding, padding, width - padding * 2, height - padding * 2)
	end

	self.panel.OnMousePressed = function(panel, key)
		if (key == MOUSE_LEFT) then
			self:OpenPicker()
		end
	end
end

function PANEL:OpenPicker()
	if (IsValid(self.picker)) then
		self.picker:Remove()
		return
	end

	self.picker = vgui.Create("ixSettingsRowColorPicker")
	self.picker:Attach(self)
	self.picker:SetValue(self.color)

	self.picker.OnValueChanged = function(panel)
		local newColor = panel:GetValue()

		if (newColor != self.color) then
			self.color = newColor
			self:OnValueChanged(newColor)
		end
	end

	self.picker.OnValueUpdated = function(panel)
		self.color = panel:GetValue()
	end
end

function PANEL:SetValue(value)
	self.color = Color(value.r or 255, value.g or 255, value.b or 255, value.a or 255)
end

function PANEL:GetValue()
	return self.color
end

function PANEL:PerformLayout(width, height)
	surface.SetFont("BlackwatchGenericFont12")
	local totalWidth = surface.GetTextSize("999")

	self.panel:SetSize(totalWidth + self.padding * 2, height)
end

vgui.Register("ixSettingsRowColor", PANEL, "ixSettingsRow")

-- color setting picker
DEFINE_BASECLASS("Panel")
PANEL = {}

AccessorFunc(PANEL, "bDeleteSelf", "DeleteSelf", FORCE_BOOL)

function PANEL:Init()
	self.m_bIsMenuComponent = true
	self.bDeleteSelf = true

	self.realHeight = 200
	self.height = 200
	self:SetSize(250, 200)
	self:DockPadding(4, 4, 4, 4)

	self.picker = self:Add("DColorMixer")
	self.picker:Dock(FILL)
	self.picker.ValueChanged = function()
		self:OnValueUpdated()
	end

	self:MakePopup()
	RegisterDermaMenuForClose(self)
end

function PANEL:SetValue(value)
	self.picker:SetColor(Color(value.r or 255, value.g or 255, value.b or 255, value.a or 255))
end

function PANEL:GetValue()
	return self.picker:GetColor()
end

function PANEL:Attach(panel)
	self.attached = panel
end

function PANEL:Think()
	local panel = self.attached

	if (IsValid(panel)) then
		local width, height = self:GetSize()
		local x, y = panel:LocalToScreen(0, 0)

		self:SetPos(
			math.Clamp(x + panel:GetWide() - width, 0, ScrW() - width),
			math.Clamp(y + panel:GetTall(), 0, ScrH() - height)
		)
	end
end

function PANEL:Paint(width, height)
	DrawRowPanel(0, 0, width, height, false)
end

function PANEL:OnValueChanged()
end

function PANEL:OnValueUpdated()
end

function PANEL:Remove()
	if (self.bClosing) then
		return
	end

	self:OnValueChanged()

	self.bClosing = true
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
	BaseClass.Remove(self)
end

vgui.Register("ixSettingsRowColorPicker", PANEL, "EditablePanel")

-- number setting
PANEL = {}

function PANEL:Init()
	self.setting = self:Add("ixNumSlider")
	self.setting.nextUpdate = 0
	self.bNumberChanging = false
	self.setting:Dock(RIGHT)
	self.setting.OnValueChanged = function(panel)
		if (self.bNumberChanging) then
			EmitNumberEnd()
			self.bNumberChanging = false
		end

		self:OnValueChanged(self:GetValue())
	end
	self.setting.OnValueUpdated = function(panel)
		if (SysTime() > panel.nextUpdate) then
			EmitNumberStep()
			panel.nextUpdate = SysTime() + 0.06
		end

		self.bNumberChanging = true
	end

	local panel = self.setting:GetLabel()
	panel:SetFont("BlackwatchGenericFont10")
	panel:SetTextColor(COLOR_TEXT)
	panel:SizeToContents()
	panel:SetCursor("hand")
	panel:SetMouseInputEnabled(true)
	panel.OnMousePressed = function(_, key)
		if (key == MOUSE_LEFT) then
			self:OpenEntry()
		end
	end
	panel.Paint = function(label, width, height)
		surface.SetDrawColor(derma.GetColor("DarkerBackground", self))
		surface.DrawRect(0, 0, width, height)
		label:SetTextColor(COLOR_TEXT)
	end

	local slider = self.setting:GetSlider()
	slider.Paint = function(sliderPanel, width, height)
		local fraction = math.Clamp(sliderPanel:GetVisualFraction(), 0, 1)
		local fillWidth = math.floor(width * fraction)

		surface.SetDrawColor(COLOR_SLIDER_BG)
		surface.DrawRect(0, 0, width, height)

		if (fillWidth > 0) then
			surface.SetDrawColor(COLOR_FILL_SOFT)
			surface.DrawRect(0, 0, fillWidth, height)
			surface.SetDrawColor(COLOR_FILL)
			surface.DrawRect(0, height - 2, fillWidth, 2)
		end
	end
end

function PANEL:OpenEntry()
	if (IsValid(self.entry)) then
		self.entry:Remove()
		return
	end

	self.entry = vgui.Create("ixSettingsRowNumberEntry")
	self.entry:Attach(self)
	self.entry:SetValue(self:GetValue(), true)
	self.entry.OnValueChanged = function(panel)
		local value = math.Round(panel:GetValue(), self:GetDecimals())

		if (value != self:GetValue()) then
			self:SetValue(value, true)
			self:OnValueChanged(value)
		end
	end
end

function PANEL:SetValue(value, bNoNotify)
	self.setting:SetValue(value, bNoNotify)
end

function PANEL:GetValue()
	return self.setting:GetValue()
end

function PANEL:SetMin(value)
	self.setting:SetMin(value)
end

function PANEL:SetMax(value)
	self.setting:SetMax(value)
end

function PANEL:SetDecimals(value)
	self.setting:SetDecimals(value)
end

function PANEL:GetDecimals()
	return self.setting:GetDecimals()
end

function PANEL:PerformLayout(width, height)
	self.setting:SetWide(width * 0.5)
end

vgui.Register("ixSettingsRowNumber", PANEL, "ixSettingsRow")

-- number setting entry
DEFINE_BASECLASS("Panel")
PANEL = {}

AccessorFunc(PANEL, "bDeleteSelf", "DeleteSelf", FORCE_BOOL)

function PANEL:Init()
	surface.SetFont("BlackwatchGenericFont12")
	local width, height = surface.GetTextSize("999999")

	self.m_bIsMenuComponent = true
	self.bDeleteSelf = true

	self.realHeight = 200
	self.height = 200
	self:SetSize(width, height)
	self:DockPadding(4, 4, 4, 4)

	self.textEntry = self:Add("ixTextEntry")
	self.textEntry:SetNumeric(true)
	self.textEntry:SetFont("BlackwatchGenericFont10")
	self.textEntry:Dock(FILL)
	self.textEntry:RequestFocus()
	self.textEntry.OnEnter = function()
		self:Remove()
	end

	self:MakePopup()
	RegisterDermaMenuForClose(self)
end

function PANEL:SetValue(value, bInitial)
	value = tostring(value)
	self.textEntry:SetValue(value)

	if (bInitial) then
		self.textEntry:SetCaretPos(value:utf8len())
	end
end

function PANEL:GetValue()
	return tonumber(self.textEntry:GetValue()) or 0
end

function PANEL:Attach(panel)
	self.attached = panel
end

function PANEL:Think()
	local panel = self.attached

	if (IsValid(panel)) then
		local width, height = self:GetSize()
		local x, y = panel:LocalToScreen(0, 0)

		self:SetPos(
			math.Clamp(x + panel:GetWide() - width, 0, ScrW() - width),
			math.Clamp(y + panel:GetTall(), 0, ScrH() - height)
		)
	end
end

function PANEL:Paint(width, height)
	DrawRowPanel(0, 0, width, height, false)
end

function PANEL:OnValueChanged()
end

function PANEL:OnValueUpdated()
end

function PANEL:Remove()
	if (self.bClosing) then
		return
	end

	self:OnValueChanged()

	self.bClosing = true
	self:SetMouseInputEnabled(false)
	self:SetKeyboardInputEnabled(false)
	BaseClass.Remove(self)
end

vgui.Register("ixSettingsRowNumberEntry", PANEL, "EditablePanel")

-- string setting
PANEL = {}

function PANEL:Init()
	self.setting = self:Add("ixTextEntry")
	self.setting:Dock(RIGHT)
	self.setting:SetFont("BlackwatchGenericFont10")
	self.setting:SetTextColor(COLOR_TEXT)
	self.setting:SetBackgroundColor(Color(18, 22, 28, 230))
	self.setting.OnEnter = function()
		self:OnValueChanged(self:GetValue())
	end
end

function PANEL:SetValue(value)
	self.setting:SetValue(tostring(value))
end

function PANEL:GetValue()
	return self.setting:GetValue()
end

function PANEL:PerformLayout(width, height)
	self.setting:SetWide(width * 0.5)
end

vgui.Register("ixSettingsRowString", PANEL, "ixSettingsRow")

-- bool setting
PANEL = {}

function PANEL:Init()
	self.setting = self:Add("ixCheckBox")
	self.setting:Dock(RIGHT)
	if (self.setting.SetFont) then
		self.setting:SetFont("BlackwatchGenericFont10")
	end
	if (self.setting.SetEnabledText) then
		self.setting:SetEnabledText("YES")
	end
	if (self.setting.SetDisabledText) then
		self.setting:SetDisabledText("NO")
	end
	if (self.setting.SizeToContents) then
		self.setting:SizeToContents()
	end
	self.setting.GetAudioFeedback = function()
		return toggleSound, 70, 100, 0.6
	end
	self.setting.Paint = function(panel, width, height)
		surface.SetDrawColor(derma.GetColor("DarkerBackground", panel))
		surface.DrawRect(0, 0, width, height)

		local offset = panel.animationOffset or 0
		surface.SetFont(panel:GetFont() or "BlackwatchGenericFont10")

		local text = panel:GetDisabledText() or "NO"
		local textWidth, textHeight = surface.GetTextSize(text)
		local y = offset * -textHeight

		surface.SetTextColor(COLOR_TEXT)
		surface.SetTextPos(width * 0.5 - textWidth * 0.5, y + height * 0.5 - textHeight * 0.5)
		surface.DrawText(text)

		text = panel:GetEnabledText() or "YES"
		y = y + textHeight
		textWidth, textHeight = surface.GetTextSize(text)

		surface.SetTextColor(COLOR_TEXT)
		surface.SetTextPos(width * 0.5 - textWidth * 0.5, y + height * 0.5 - textHeight * 0.5)
		surface.DrawText(text)
	end
	self.setting.DoClick = function(panel)
		self:OnValueChanged(self:GetValue())
	end
end

function PANEL:SetValue(bValue)
	bValue = tobool(bValue)

	self.setting:SetChecked(bValue, true)
end

function PANEL:GetValue()
	return self.setting:GetChecked()
end

vgui.Register("ixSettingsRowBool", PANEL, "ixSettingsRow")

-- array setting
PANEL = {}

function PANEL:Init()
	self.array = {}

	self.setting = self:Add("DComboBox")
	self.setting:Dock(RIGHT)
	self.setting:SetFont("BlackwatchGenericFont10")
	self.setting:SetTextColor(COLOR_TEXT)
	self.setting.OnSelect = function(panel)
		self:OnValueChanged(self:GetValue())

		panel:SizeToContents()
		panel:SetWide(panel:GetWide() + 12)

		if (!self.bInitial) then
			EmitChange()
		end
	end
end

function PANEL:Populate(key, info)
	if (!isfunction(info.populate)) then
		ErrorNoHalt(string.format("expected populate function for array option '%s'", key))
		return
	end

	local entries = info.populate()
	local i = 1

	for k, v in pairs(entries) do
		self.setting:AddChoice(v, k)
		self.array[k] = i

		i = i + 1
	end
end

function PANEL:SetValue(value)
	self.bInitial = true
		self.setting:ChooseOptionID(self.array[value])
	self.bInitial = false
end

function PANEL:GetValue()
	return select(2, self.setting:GetSelected())
end

function PANEL:PerformLayout(width, height)
	self.setting:SetWide(width * 0.5)
end

vgui.Register("ixSettingsRowArray", PANEL, "ixSettingsRow")

-- settings row
PANEL = {}

AccessorFunc(PANEL, "backgroundIndex", "BackgroundIndex", FORCE_NUMBER)
AccessorFunc(PANEL, "bShowReset", "ShowReset", FORCE_BOOL)

function PANEL:Init()
	self:DockPadding(4, 4, 4, 4)

	self.text = self:Add("DLabel")
	self.text:Dock(LEFT)
	self.text:SetFont("BlackwatchGenericFont10")
	self.text:SetTextColor(COLOR_TEXT)
	self.text:SetExpensiveShadow(1, color_black)

	self.backgroundIndex = 0
end

function PANEL:SetShowReset(value, name, default)
	value = tobool(value)

	if (value and !IsValid(self.reset)) then
		self.reset = self:Add("DButton")
		self.reset:SetFont("BlackwatchGenericFont8")
		self.reset:SetText("x")
		self.reset:SetTextColor(ColorAlpha(derma.GetColor("Warning", self), 100))
		self.reset:Dock(LEFT)
		self.reset:DockMargin(2, 1, 0, 0)
		self.reset:SizeToContents()
		self.reset.Paint = nil
		self.reset.DoClick = function()
			EmitChange(100)
			self:OnResetClicked()
		end
		self.reset:SetHelixTooltip(function(tooltip)
			local title = tooltip:AddRow("title")
			title:SetImportant()
			title:SetText(L("resetDefault"))
			title:SetBackgroundColor(derma.GetColor("Warning", self))
			title:SizeToContents()

			local description = tooltip:AddRow("description")
			description:SetText(L("resetDefaultDescription", tostring(name), tostring(default)))
			description:SizeToContents()
		end)
	elseif (!value and IsValid(self.reset)) then
		self.reset:Remove()
	end

	self.bShowReset = value
end

function PANEL:Think()
	if (IsValid(self.reset)) then
		self.reset:SetVisible(self:IsHovered() or self:IsOurChild(vgui.GetHoveredPanel()))
	end
end

function PANEL:OnResetClicked()
end

function PANEL:GetLabel()
	return self.text
end

function PANEL:SetText(text)
	self.text:SetText(text)
	self:SizeToContents()
end

function PANEL:GetText()
	return self.text:GetText()
end

function PANEL:GetValue()
end

function PANEL:SetValue(value)
end

function PANEL:Populate(key, info)
end

function PANEL:OnValueChanged(newValue)
end

function PANEL:SizeToContents()
	local _, top, _, bottom = self:GetDockPadding()

	self.text:SizeToContents()
	self:SetTall(self.text:GetTall() + top + bottom)
	self.ixRealHeight = self:GetTall()
	self.ixHeight = self.ixRealHeight
end

function PANEL:Paint(width, height)
	local accent = self.backgroundIndex == 0
	DrawRowPanel(0, 0, width, height, accent)
end

vgui.Register("ixSettingsRow", PANEL, "EditablePanel")

-- settings panel
PANEL = {}

function PANEL:Init()
	self:Dock(FILL)
	self.rows = {}
	self.categories = {}

	DEFINE_BASECLASS("DScrollPanel")

	self.canvas = self:Add("DScrollPanel")
	self.canvas:Dock(FILL)
	self.canvas.PerformLayout = function(panel)
		BaseClass.PerformLayout(panel)

		if (!panel.VBar.Enabled) then
			panel.pnlCanvas:SetWide(panel:GetWide() - panel.VBar:GetWide())
		end
	end

	local vbar = self.canvas:GetVBar()
	vbar:SetWide(6)
	vbar:SetHideButtons(true)
	vbar.Paint = function(_, width, height)
		surface.SetDrawColor(30, 34, 42, 220)
		surface.DrawRect(0, 0, width, height)
	end
	vbar.btnGrip.Paint = function(_, width, height)
		surface.SetDrawColor(80, 88, 100, 200)
		surface.DrawRect(0, 0, width, height)
	end
end

function PANEL:GetRowPanelName(type)
	return panelMap[type] or "ixSettingsRow"
end

function PANEL:AddCategory(name)
	local panel = self.categories[name]

	if (!IsValid(panel)) then
		panel = self.canvas:Add("ixCategoryPanel")
		panel:SetText(name)
		panel.Paint = function(categoryPanel, width, height)
			local text = categoryPanel:GetText() or ""
			local color = ix.config.Get("color")
			local skin = categoryPanel:GetSkin()
			local blurFont = (skin and skin.fontCategoryBlur) or "BlackwatchGenericFont12"
			local textFont = (skin and skin.fontCategory) or "BlackwatchGenericFont12"

			surface.SetFont(blurFont)
			local textHeight = select(2, surface.GetTextSize(text)) + 6

			surface.SetDrawColor(0, 0, 0, 100)
			surface.DrawRect(0, textHeight, width, height - textHeight)

			derma.SkinFunc("DrawImportantBackground", 0, 0, width, textHeight, color)

			surface.SetTextColor(color_black)
			surface.SetTextPos(4, 4)
			surface.DrawText(text)

			surface.SetFont(textFont)
			surface.SetTextColor(color_white)
			surface.SetTextPos(4, 4)
			surface.DrawText(text)

			surface.SetDrawColor(color)
			surface.DrawOutlinedRect(0, 0, width, height)

			return 1, textHeight, 1, 1
		end
		panel:Dock(TOP)
		panel:DockMargin(0, 8, 0, 0)

		self.categories[name] = panel
		return panel
	end
end

function PANEL:AddRow(type, category)
	category = self.categories[category]
	local id = panelMap[type]

	if (!id) then
		ErrorNoHalt("attempted to create row with unimplemented type '" .. tostring(ix.type[type]) .. "'\n")
		id = "ixSettingsRow"
	end

	local panel = (IsValid(category) and category or self.canvas):Add(id)
	panel:Dock(TOP)
	panel:SetBackgroundIndex(#self.rows % 2)

	self.rows[#self.rows + 1] = panel
	return panel
end

function PANEL:GetRows()
	return self.rows
end

function PANEL:Clear()
	for _, v in ipairs(self.rows) do
		if (IsValid(v)) then
			v:Remove()
		end
	end

	self.rows = {}
end

function PANEL:SetSearchEnabled(bValue)
	if (!bValue) then
		if (IsValid(self.searchEntry)) then
			self.searchEntry:Remove()
		end

		return
	end

	self.searchEntry = self:Add("ixIconTextEntry")
	self.searchEntry:Dock(TOP)
	self.searchEntry:SetEnterAllowed(false)
	self.searchEntry:SetBackgroundColor(ColorAlpha(COLOR_ACCENT, 55))
	if (self.searchEntry.SetIconColor) then
		self.searchEntry:SetIconColor(ColorAlpha(COLOR_ACCENT, 220))
	end
	if (self.searchEntry.SetTextColor) then
		self.searchEntry:SetTextColor(COLOR_ACCENT)
	end

	self.searchEntry.OnChange = function(entry)
		self:FilterRows(entry:GetValue())
	end
end

function PANEL:FilterRows(query)
	query = string.PatternSafe(query:lower())

	local bEmpty = query == ""

	for categoryName, category in pairs(self.categories) do
		category.size = 0
		category:CreateAnimation(0.5, {
			index = 21,
			target = {size = 1},

			Think = function(animation, panel)
				panel:SizeToContents()
			end
		})

		for _, row in ipairs(category:GetChildren()) do
			local bFound = bEmpty or row:GetText():lower():find(query) or categoryName:lower():find(query)

			row:SetVisible(true)
			row:CreateAnimation(0.5, {
				index = 21,
				target = {ixHeight = bFound and row.ixRealHeight or 0},
				easing = "outQuint",

				Think = function(animation, panel)
					panel:SetTall(bFound and math.min(panel.ixHeight + 2, panel.ixRealHeight) or math.max(panel.ixHeight - 2, 0))
				end,

				OnComplete = function(animation, panel)
					panel:SetVisible(bFound)

					if (ix.option.Get("disableAnimations", false)) then
						category:SizeToContents()
					end
				end
			})
		end
	end
end

function PANEL:Paint(width, height)
	surface.SetDrawColor(COLOR_PANEL)
	surface.DrawRect(0, 0, width, height)
	surface.SetDrawColor(COLOR_BORDER)
	surface.DrawOutlinedRect(0, 0, width, height, 1)
end

function PANEL:SizeToContents()
	for _, v in pairs(self.categories) do
		v:SizeToContents()
	end
end

vgui.Register("ixSettings", PANEL, "Panel")

hook.Add("CreateMenuButtons", "ixSettings", function(tabs)
	tabs["settings"] = tabs["settings"] or {}
	local settings = tabs["settings"]

	settings.PopulateTabButton = function(info, button)
		button:SetIcon("mrp/icons/settings.png")
		button:SetText("")
		button:SetTall(ScreenScale(48))
	end

	settings.Create = function(info, container)
		local panel = container:Add("ixSettings")
		panel:SetSearchEnabled(true)

		for category, options in SortedPairs(ix.option.GetAllByCategories(true)) do
			category = L(category)
			panel:AddCategory(category)

			table.sort(options, function(a, b)
				return L(a.phrase) < L(b.phrase)
			end)

			for _, data in pairs(options) do
				local key = data.key
				local row = panel:AddRow(data.type, category)
				local value = ix.util.SanitizeType(data.type, ix.option.Get(key))

				row:SetText(L(data.phrase))
				row:Populate(key, data)

				if (data.type == ix.type.number) then
					row:SetMin(data.min or 0)
					row:SetMax(data.max or 10)
					row:SetDecimals(data.decimals or 0)
				end

				row:SetValue(value, true)
				row:SetShowReset(value != data.default, key, data.default)
				row.OnValueChanged = function()
					local newValue = row:GetValue()

					row:SetShowReset(newValue != data.default, key, data.default)
					ix.option.Set(key, newValue)
				end

				row.OnResetClicked = function()
					row:SetShowReset(false)
					row:SetValue(data.default, true)

					ix.option.Set(key, data.default)
				end

				row:GetLabel():SetHelixTooltip(function(tooltip)
					local title = tooltip:AddRow("name")
					title:SetImportant()
					title:SetText(key)
					title:SizeToContents()
					title:SetMaxWidth(math.max(title:GetMaxWidth(), ScrW() * 0.5))

					local description = tooltip:AddRow("description")
					description:SetText(L(data.description))
					description:SizeToContents()
				end)
			end
		end

		panel:SizeToContents()
		container.panel = panel
	end

	settings.OnSelected = function(info, container)
		container.panel.searchEntry:RequestFocus()
	end

	settings.Sections = settings.Sections or {}

	settings.Sections["config"] = {
		Create = function(info, container)
			container:Add("ixConfigManager")
		end,

		OnSelected = function(info, container)
			if (IsValid(container.panel) and container.panel.searchEntry) then
				container.panel.searchEntry:RequestFocus()
			end
		end,

		Sections = {
			["plugins"] = {
				Create = function(info, container)
					ix.gui.pluginManager = container:Add("ixPluginManager")
				end,

				OnSelected = function(info, container)
					if (IsValid(ix.gui.pluginManager) and ix.gui.pluginManager.searchEntry) then
						ix.gui.pluginManager.searchEntry:RequestFocus()
					end
				end
			}
		}
	}

	settings.Sections["help"] = {
		Create = function(info, container)
			container:Add("ixHelpMenu")
		end
	}
end)
