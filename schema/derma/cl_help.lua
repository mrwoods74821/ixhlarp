
local COLOR_PANEL = Color(24, 28, 34, 245)
local COLOR_BORDER = Color(60, 68, 80, 120)
local COLOR_TEXT = Color(226, 230, 234)
local COLOR_TEXT_DIM = Color(140, 150, 165)
local COLOR_ACCENT = Color(80, 140, 220)

local function DrawDarkPanel(x, y, w, h, accent)
	surface.SetDrawColor(COLOR_PANEL)
	surface.DrawRect(x, y, w, h)
	surface.SetDrawColor(COLOR_BORDER)
	surface.DrawOutlinedRect(x, y, w, h, 1)

	if (accent) then
		surface.SetDrawColor(ColorAlpha(COLOR_ACCENT, 60))
		surface.DrawRect(x, y, 2, h)
	end
end

local PANEL = {}

AccessorFunc(PANEL, "maxWidth", "MaxWidth", FORCE_NUMBER)

function PANEL:Init()
	self:SetWide(300)
	self:Dock(LEFT)
	self:DockPadding(8, 12, 8, 8)

	self.maxWidth = math.max(300, ScrW() * 0.24)
end

function PANEL:Paint(width, height)
	DrawDarkPanel(0, 0, width, height, true)
end

function PANEL:SizeToContents()
	self:SetSize(self.maxWidth, self:GetParent():GetTall())
end

vgui.Register("ixHelpMenuCategories", PANEL, "EditablePanel")

-- help menu
PANEL = {}

function PANEL:Init()
	self:Dock(FILL)

	self.categories = {}
	self.categorySubpanels = {}
	self.categoryButtons = {}
	self.categoryButtonMap = {}
	self.categoryPanel = self:Add("ixHelpMenuCategories")
	self.categoryPanel:DockMargin(0, 8, 0, 0)

	self.canvasPanel = self:Add("EditablePanel")
	self.canvasPanel:Dock(FILL)
	self.canvasPanel:DockMargin(0, 8, 0, 0)

	self.idlePanel = self.canvasPanel:Add("Panel")
	self.idlePanel:Dock(FILL)
	self.idlePanel:DockMargin(8, 0, 0, 0)
	self.idlePanel.Paint = function(_, width, height)
		DrawDarkPanel(0, 0, width, height, false)
		draw.SimpleText("ixhlarp", "BlackwatchTitleFont16", width * 0.5, height * 0.47, COLOR_ACCENT, TEXT_ALIGN_CENTER,
			TEXT_ALIGN_CENTER)
		draw.SimpleText(L("helpIdle"), "BlackwatchGenericFont10", width * 0.5, height * 0.54, COLOR_TEXT_DIM, TEXT_ALIGN_CENTER,
			TEXT_ALIGN_CENTER)
	end

	local categories = {}
	hook.Run("PopulateHelpMenu", categories)

	for k, v in SortedPairs(categories) do
		if (!isstring(k)) then
			ErrorNoHalt("expected string for help menu key\n")
			continue
		elseif (!isfunction(v)) then
			ErrorNoHalt(string.format("expected function for help menu entry '%s'\n", k))
			continue
		end

		self:AddCategory(k)
		self.categories[k] = v
	end

	self.categoryPanel:SizeToContents()

	if (ix.gui.lastHelpMenuTab) then
		self:OnCategorySelected(ix.gui.lastHelpMenuTab)
	end
end

function PANEL:AddCategory(name)
	local button = self.categoryPanel:Add("ixMenuSelectionButton")
	button:SetFont("BlackwatchGenericFont10")
	button:SetText(L(name))
	button:SizeToContents()
	button:SetTall(math.max(button:GetTall(), 28))
	button:Dock(name == "credits" and BOTTOM or TOP)
	button:DockMargin(0, 0, 0, 2)
	button.DoClick = function()
		self:OnCategorySelected(name)
	end
	button:SetButtonList(self.categoryButtons)

	self.categoryButtonMap[name] = button

	local panel = self.canvasPanel:Add("DScrollPanel")
	panel:SetVisible(false)
	panel:Dock(FILL)
	panel:DockMargin(8, 0, 0, 0)
	panel:GetCanvas():DockPadding(14, 12, 14, 12)

	local vbar = panel:GetVBar()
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

	panel.Paint = function(_, width, height)
		DrawDarkPanel(0, 0, width, height, false)
	end

	panel.DisableScrolling = function()
		panel:GetCanvas():SetVisible(false)
		panel:GetVBar():SetVisible(false)
		panel.OnChildAdded = function() end
	end

	self.categorySubpanels[name] = panel
end

function PANEL:OnCategorySelected(name)
	local panel = self.categorySubpanels[name]
	local button = self.categoryButtonMap[name]

	if (!IsValid(panel) or !IsValid(button)) then
		return
	end

	if (!panel.bPopulated) then
		self.categories[name](panel:GetCanvas())
		panel.bPopulated = true
	end

	if (IsValid(self.activeCategory)) then
		self.activeCategory:SetVisible(false)
	end

	button:SetSelected(true)

	panel:SetVisible(true)
	self.idlePanel:SetVisible(false)

	self.activeCategory = panel
	ix.gui.lastHelpMenuTab = name
end

vgui.Register("ixHelpMenu", PANEL, "EditablePanel")

local function DrawHelix(width, height, color)
	local segments = 76
	local radius = math.min(width, height) * 0.375

	surface.SetTexture(-1)

	for i = 1, math.ceil(segments) do
		local angle = math.rad((i / segments) * -360)
		local x = width * 0.5 + math.sin(angle + math.pi * 2) * radius
		local y = height * 0.5 + math.cos(angle + math.pi * 2) * radius
		local barOffset = math.sin(SysTime() + i * 0.5)
		local barHeight = barOffset * radius * 0.25

		if (barOffset > 0) then
			surface.SetDrawColor(color)
		else
			surface.SetDrawColor(color.r * 0.5, color.g * 0.5, color.b * 0.5, color.a)
		end

		surface.DrawTexturedRectRotated(x, y, 4, barHeight, math.deg(angle))
	end
end

-- Help is now a sub-category of Settings
-- hook.Add("CreateMenuButtons", "ixHelpMenu", function(tabs)
-- 	tabs["help"] = function(container)
-- 		container:Add("ixHelpMenu")
-- 	end
-- end)

hook.Add("PopulateHelpMenu", "ixHelpMenu", function(tabs)
	tabs["commands"] = function(container)
		-- info text
		local info = container:Add("DLabel")
		info:SetFont("BlackwatchGenericFont8")
		info:SetText(L("helpCommands"))
		info:SetContentAlignment(5)
		info:SetTextColor(color_white)
		info:SetExpensiveShadow(1, color_black)
		info:Dock(TOP)
		info:DockMargin(0, 0, 0, 8)
		info:SizeToContents()
		info:SetTall(info:GetTall() + 16)

		info.Paint = function(_, width, height)
			surface.SetDrawColor(ColorAlpha(COLOR_ACCENT, 120))
			surface.DrawRect(0, 0, width, height)
		end

		-- commands
		for uniqueID, command in SortedPairs(ix.command.list) do
			if (command.OnCheckAccess and !command:OnCheckAccess(LocalPlayer())) then
				continue
			end

			local bIsAlias = false
			local aliasText = ""

			if (command.alias) then
				local alias = istable(command.alias) and command.alias or {command.alias}

				for _, v in ipairs(alias) do
					if (v:lower() == uniqueID) then
						bIsAlias = true
						break
					end

					aliasText = aliasText .. ", /" .. v
				end

				if (bIsAlias) then
					continue
				end
			end

			-- command name
			local title = container:Add("DLabel")
			title:SetFont("BlackwatchGenericFont10")
			title:SetText("/" .. command.name .. aliasText)
			title:Dock(TOP)
			title:SetTextColor(ix.config.Get("color"))
			title:SetExpensiveShadow(1, color_black)
			title:SizeToContents()

			-- syntax
			local syntaxText = command.syntax
			local syntax

			if (syntaxText != "" and syntaxText != "[none]") then
				syntax = container:Add("DLabel")
				syntax:SetFont("BlackwatchGenericFont10")
				syntax:SetText(syntaxText)
				syntax:Dock(TOP)
				syntax:SetTextColor(color_white)
				syntax:SetExpensiveShadow(1, color_black)
				syntax:SetWrap(true)
				syntax:SetAutoStretchVertical(true)
				syntax:SizeToContents()
			end

			-- description
			local descriptionText = command:GetDescription()

			if (descriptionText != "") then
				local description = container:Add("DLabel")
				description:SetFont("BlackwatchGenericFont8")
				description:SetText(descriptionText)
				description:Dock(TOP)
				description:SetTextColor(color_white)
				description:SetExpensiveShadow(1, color_black)
				description:SetWrap(true)
				description:SetAutoStretchVertical(true)
				description:SizeToContents()
				description:DockMargin(0, 0, 0, 8)
			elseif (syntax) then
				syntax:DockMargin(0, 0, 0, 8)
			else
				title:DockMargin(0, 0, 0, 8)
			end
		end
	end

	tabs["flags"] = function(container)
		-- info text
		local info = container:Add("DLabel")
		info:SetFont("BlackwatchGenericFont8")
		info:SetText(L("helpFlags"))
		info:SetContentAlignment(5)
		info:SetTextColor(color_white)
		info:SetExpensiveShadow(1, color_black)
		info:Dock(TOP)
		info:DockMargin(0, 0, 0, 8)
		info:SizeToContents()
		info:SetTall(info:GetTall() + 16)

		info.Paint = function(_, width, height)
			surface.SetDrawColor(ColorAlpha(COLOR_ACCENT, 120))
			surface.DrawRect(0, 0, width, height)
		end

		-- flags
		for k, v in SortedPairs(ix.flag.list) do
			local hasFlag = LocalPlayer():GetCharacter():HasFlags(k)
			local background = ColorAlpha(
				hasFlag and COLOR_ACCENT or derma.GetColor("Error", info), 88
			)

			local panel = container:Add("Panel")
			panel:Dock(TOP)
			panel:DockMargin(0, 0, 0, 8)
			panel:DockPadding(4, 4, 4, 4)
			panel.Paint = function(_, width, height)
				derma.SkinFunc("DrawImportantBackground", 0, 0, width, height, background)
			end

			local flag = panel:Add("DLabel")
			flag:SetFont("BlackwatchGenericFont10")
			flag:SetText(string.format("[%s]", k))
			flag:Dock(LEFT)
			flag:SetTextColor(color_white)
			flag:SetExpensiveShadow(1, color_black)
			flag:SetTextInset(4, 0)
			flag:SizeToContents()
			flag:SetTall(flag:GetTall() + 8)

			local description = panel:Add("DLabel")
			description:SetFont("BlackwatchGenericFont10")
			description:SetText(v.description)
			description:Dock(FILL)
			description:SetTextColor(color_white)
			description:SetExpensiveShadow(1, color_black)
			description:SetTextInset(8, 0)
			description:SizeToContents()
			description:SetTall(description:GetTall() + 8)

			panel:SizeToChildren(false, true)
		end
	end

	tabs["plugins"] = function(container)
		for _, v in SortedPairsByMemberValue(ix.plugin.list, "name") do
			-- name
			local title = container:Add("DLabel")
			title:SetFont("BlackwatchGenericFont10")
			title:SetText(v.name or "Unknown")
			title:Dock(TOP)
			title:SetTextColor(ix.config.Get("color"))
			title:SetExpensiveShadow(1, color_black)
			title:SizeToContents()

			-- author
			local author = container:Add("DLabel")
			author:SetFont("BlackwatchGenericFont8")
			author:SetText(string.format("%s: %s", L("author"), v.author))
			author:Dock(TOP)
			author:SetTextColor(color_white)
			author:SetExpensiveShadow(1, color_black)
			author:SetWrap(true)
			author:SetAutoStretchVertical(true)
			author:SizeToContents()

			-- description
			local descriptionText = v.description

			if (descriptionText != "") then
				local description = container:Add("DLabel")
				description:SetFont("BlackwatchGenericFont8")
				description:SetText(descriptionText)
				description:Dock(TOP)
				description:SetTextColor(color_white)
				description:SetExpensiveShadow(1, color_black)
				description:SetWrap(true)
				description:SetAutoStretchVertical(true)
				description:SizeToContents()
				description:DockMargin(0, 0, 0, 8)
			else
				author:DockMargin(0, 0, 0, 8)
			end
		end
	end
end)
