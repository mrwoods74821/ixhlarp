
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

function PANEL:Init()
	self:SetWide(300)
	self:Dock(LEFT)
	self:DockPadding(8, 12, 8, 8)
end

function PANEL:Paint(width, height)
	DrawDarkPanel(0, 0, width, height, true)
end

function PANEL:SizeToContents()
	self:SetSize(self.maxWidth or 300, self:GetParent():GetTall())
end

vgui.Register("ixStatsCategories", PANEL, "Panel")

local PANEL = {}

function PANEL:Init()
	self:DockPadding(8, 12, 8, 8)
end

function PANEL:Paint(width, height)
	DrawDarkPanel(0, 0, width, height, false)
end

function PANEL:SetCharacter(character)
	self.character = character
	self:Rebuild()
end

function PANEL:Rebuild()
	for _, child in pairs(self:GetChildren()) do
		if (IsValid(child)) then
			child:Remove()
		end
	end

	local character = self.character
	if (!character) then return end

	local scroll = self:Add("DScrollPanel")
	scroll:Dock(FILL)
	scroll:GetVBar():SetWide(4)
	scroll:GetVBar():SetHideButtons(true)
	scroll:GetVBar().Paint = function(_, w, h)
		surface.SetDrawColor(30, 34, 42, 220)
		surface.DrawRect(0, 0, w, h)
	end
	scroll:GetVBar().btnGrip.Paint = function(_, w, h)
		surface.SetDrawColor(80, 88, 100, 200)
		surface.DrawRect(0, 0, w, h)
	end

	-- Header
	local header = scroll:Add("DLabel")
	header:Dock(TOP)
	header:SetFont("ixCleanFontLarge")
	header:SetTextColor(COLOR_TEXT)
	header:SetText("PERSONNEL FILE")
	header:SizeToContents()
	header:DockMargin(4, 4, 4, 12)

	-- Basic Info
	local function AddInfoRow(label, value)
		if (!value or value == "") then return end
		local row = scroll:Add("DLabel")
		row:Dock(TOP)
		row:SetFont("ixCleanFontSmall")
		row:SetTextColor(COLOR_TEXT_DIM)
		row:SetText(label .. ": " .. value)
		row:SizeToContents()
		row:DockMargin(4, 0, 4, 4)
		row:SetWrap(true)
		row:SetAutoStretchVertical(true)
	end

	AddInfoRow("NAME", character:GetName())
	AddInfoRow("DESCRIPTION", character:GetDescription())
	AddInfoRow("FACTION", team.GetName(character:GetFaction()))
	AddInfoRow("CLASS", ix.class.list[character:GetClass()] and ix.class.list[character:GetClass()].name or "N/A")
	AddInfoRow("TOKENS", ix.currency.Get(character:GetMoney()))

	-- Bio Info
	local faction = character:GetFaction()
	if (faction == FACTION_VORTIGAUNT) then
		AddInfoRow("ORIGIN", character:GetData("bio_vort_origin", ""))
		AddInfoRow("KIN", character:GetData("bio_vort_kin", ""))
		AddInfoRow("CAPTURE", character:GetData("bio_vort_capture", ""))
		AddInfoRow("ROLE", character:GetData("bio_vort_role", ""))
	else
		AddInfoRow("BIRTHPLACE", character:GetData("bio_birthplace", ""))
		AddInfoRow("TRANSFERRED FROM", character:GetData("bio_transferfrom", ""))
		AddInfoRow("OCCUPATION", character:GetData("bio_occupation", ""))
		AddInfoRow("REASON", character:GetData("bio_reason", ""))
	end

	-- Traits
	local traits = character:GetTraits()
	local traitList = character.GetTraitsDisplayValue and character:GetTraitsDisplayValue() or {}
	if (#traitList > 0) then
		local tHeader = scroll:Add("DLabel")
		tHeader:Dock(TOP)
		tHeader:SetFont("ixCleanFont")
		tHeader:SetTextColor(COLOR_ACCENT)
		tHeader:SetText("TRAITS")
		tHeader:SizeToContents()
		tHeader:DockMargin(4, 16, 4, 4)

		for _, trait in ipairs(traitList) do
			local name = trait.name or "Unknown"
			local cost = trait.cost or 0
			local desc = trait.description or ""
			local sign = cost > 0 and "+" or ""

			local row = scroll:Add("DLabel")
			row:Dock(TOP)
			row:SetFont("ixCleanFontSmall")
			row:SetTextColor(cost > 0 and Color(100, 220, 100) or Color(220, 100, 100))
			row:SetText(name .. " (" .. sign .. cost .. ")")
			row:SizeToContents()
			row:DockMargin(4, 0, 4, 2)

			if (desc != "") then
				local drow = scroll:Add("DLabel")
				drow:Dock(TOP)
				drow:SetFont("ixCleanFontSmall")
				drow:SetTextColor(COLOR_TEXT_DIM)
				drow:SetText(desc)
				drow:SizeToContents()
				drow:DockMargin(4, 0, 4, 6)
				drow:SetWrap(true)
				drow:SetAutoStretchVertical(true)
			end
		end
	end

	-- Skills
	if (ix.skills and ix.skills.List) then
		local sHeader = scroll:Add("DLabel")
		sHeader:Dock(TOP)
		sHeader:SetFont("ixCleanFont")
		sHeader:SetTextColor(COLOR_ACCENT)
		sHeader:SetText("SKILLS")
		sHeader:SizeToContents()
		sHeader:DockMargin(4, 16, 4, 4)

		local skillData = character.GetSkills and character:GetSkills() or ""
		local skillMap = {}
		for id in string.gmatch(skillData, "[^,]+") do
			id = string.Trim(id)
			if (id != "") then
				skillMap[id] = true
			end
		end

		for id, skill in SortedPairs(ix.skills.List) do
			local hasSkill = skillMap[id] == true
			local sRow = scroll:Add("Panel")
			sRow:Dock(TOP)
			sRow:SetTall(44)
			sRow:DockMargin(4, 0, 4, 4)

			function sRow:Paint(w, h)
				surface.SetDrawColor(18, 22, 28, 220)
				surface.DrawRect(0, 0, w, h)
				surface.SetDrawColor(COLOR_BORDER)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end

			local icon = sRow:Add("DPanel")
			icon:Dock(LEFT)
			icon:SetWide(36)
			icon:DockMargin(4, 4, 4, 4)

			function icon:Paint(w, h)
				if (skill.icon) then
					local mat = Material(skill.icon)
					if (mat and !mat:IsError()) then
						surface.SetMaterial(mat)
						surface.SetDrawColor(hasSkill and color_white or Color(80, 80, 80))
						surface.DrawTexturedRect(0, 0, w, h)
					end
				end
			end

			local label = sRow:Add("DLabel")
			label:Dock(FILL)
			label:SetFont("ixCleanFontSmall")
			label:SetTextColor(hasSkill and COLOR_TEXT or COLOR_TEXT_DIM)
			label:SetText(skill.name or id)
			label:SetContentAlignment(4)

			local level = sRow:Add("DLabel")
			level:Dock(RIGHT)
			level:SetWide(40)
			level:SetFont("ixCleanFontSmall")
			level:SetTextColor(hasSkill and COLOR_TEXT or COLOR_TEXT_DIM)
			level:SetText("Lv.0")
			level:SetContentAlignment(6)
			level:DockMargin(0, 0, 8, 0)
		end
	end
end

vgui.Register("ixStatsContent", PANEL, "Panel")

local PANEL = {}

function PANEL:Init()
	self:SetSize(ScrW() * 0.6, ScrH() * 0.7)
	self:Center()

	self.categories = self:Add("ixStatsCategories")
	self.categories:Dock(LEFT)

	self.content = self:Add("ixStatsContent")
	self.content:Dock(FILL)

	local character = LocalPlayer():GetCharacter()
	if (character) then
		self.content:SetCharacter(character)
	end
end

vgui.Register("ixStatsMenu", PANEL, "Panel")

hook.Add("CreateMenuButtons", "ixStats", function(tabs)
	tabs["stats"] = {
		buttonColor = Color(140, 140, 140, 255),
		PopulateTabButton = function(info, button)
			button:SetIcon("icons/skills_icon.png")
			button:SetText("")
			button:SetTall(ScreenScale(48))
		end,
		Create = function(info, container)
			container:Add("ixStatsMenu")
		end
	}
end)
