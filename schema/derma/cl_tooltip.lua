-- Create custom outlined fonts for the tooltips
surface.CreateFont("ixTooltipTitle", {
	font = "Arial",
	size = 20,
	weight = 700,
	outline = true,
	antialias = true
})

surface.CreateFont("ixTooltipText", {
	font = "Arial",
	size = 15,
	weight = 400,
	outline = true,
	antialias = true
})

-- Helper to check if a panel is inside an inventory or explicitly allowed
local function IsInInventory(panel)
	local current = panel

	while (IsValid(current)) do
		if (current.invID != nil) then
			return true
		end

		if (current.ixTooltipOverride) then
			return true
		end

		current = current:GetParent()
	end

	return false
end

-- Store references to the old tooltip functions before overriding
local oldChangeTooltip = ChangeTooltip
local oldRemoveTooltip = RemoveTooltip
local tooltip
local lastHover
local SCHEMA_TIMER_NAME = "ixTooltipSchema"

function ChangeTooltip(panel, ...) -- luacheck: globals ChangeTooltip
	if (!IsValid(panel)) then
		return oldChangeTooltip(panel, ...)
	end

	-- Suppress ALL tooltips outside of inventory panels
	if (!IsInInventory(panel)) then
		return
	end

	if (!panel.ixTooltip) then
		return oldChangeTooltip(panel, ...)
	end

	oldRemoveTooltip()

	timer.Create(SCHEMA_TIMER_NAME, 0.1, 1, function()
		if (!IsValid(panel) or lastHover != panel) then
			return
		end

		tooltip = vgui.Create("ixTooltip")
		panel.ixTooltip(tooltip)
		tooltip:SizeToContents()
	end)

	lastHover = panel
end

function RemoveTooltip() -- luacheck: globals RemoveTooltip
	if (IsValid(tooltip)) then
		tooltip:Remove()
		tooltip = nil
	end

	timer.Remove(SCHEMA_TIMER_NAME)
	lastHover = nil

	return oldRemoveTooltip()
end

-- Override ixTooltipRow (individual text rows)
local ROW = vgui.GetControlTable("ixTooltipRow")
if (ROW) then
	function ROW:Init()
		self:SetFont("ixTooltipText")
		self:SetTextColor(color_white)
		self:SetTextInset(0, 0) -- Remove default insets since we have no background panel
		self:SetContentAlignment(4)
		self:Dock(TOP)

		self.maxWidth = ScrW() * 0.2
		self.bNoMinimal = false
		self.bMinimal = false
	end

	function ROW:SetImportant()
		self:SetFont("ixTooltipTitle")
		self:SetTextColor(color_white)
	end

	function ROW:Paint(width, height)
		-- Override Paint to do absolutely nothing (no background colors or borders)
	end
end

-- Override ixTooltip (the tooltip container)
local TOOLTIP = vgui.GetControlTable("ixTooltip")
if (TOOLTIP) then
	function TOOLTIP:Init()
		self.fraction = 1 -- Instant show, no laggy fade animations
		self.mousePadding = 16
		self.bDrawArrow = false -- Disable any lines or arrows pointing to the entity/cursor
		self.bHideArrowWhenRaised = true
		self.bArrowFollowEntity = false
		self.bMinimal = false

		self.lastX, self.lastY = self:GetCursorPosition()
		self.arrowX, self.arrowY = ScrW() * 0.5, ScrH() * 0.5

		self:SetAlpha(255)
		self:SetSize(0, 0)
		self:SetDrawOnTop(true)
		self:SetMouseInputEnabled(false)
	end

	function TOOLTIP:Paint(width, height)
		-- Paint only the children manually (no container background, frame, or lines)
		for _, v in ipairs(self:GetChildren()) do
			if (IsValid(v)) then
				v:PaintManual()
			end
		end
	end
end

-- Override ixTooltipMinimal (the minimal version of tooltip)
local TOOLTIP_MINIMAL = vgui.GetControlTable("ixTooltipMinimal")
if (TOOLTIP_MINIMAL) then
	function TOOLTIP_MINIMAL:Paint(width, height)
		-- Paint absolutely nothing for the background/container
	end
end
