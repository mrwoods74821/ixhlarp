-- ixFactionTerminal (2D3D content panel)
-- Renders the faction-selection menu directly on the terminal entity's screen
-- via cam.Start3D2D + PaintManual (see ix_factionterminal.lua's CLIENT Draw).
-- This is NOT a window: no DFrame, no MakePopup, no Center. It is a plain Panel
-- that exists only to be painted into a 3D2D context and hit-tested against the
-- player's crosshair (raycast handled in the entity's Think).
--
-- Loaded automatically by the plugin loader (sh_plugin.lua line 49,
-- ix.util.IncludeDir(".../derma")).

local PLUGIN = PLUGIN

-- panel surface size, in 2D3D pixels. The entity's SCREEN_SCALE maps these to
-- world units. Tall enough for a title row, four faction rows, and Sign Off.
local PANEL_W = 378
local PANEL_H = 180

-- vertical layout constants (panel pixels)
local TITLE_H = 22
local ROW_H = 22
local ROW_PAD = 3
local SIGNOFF_H = 24

local PANEL = {}

function PANEL:Init()
	self:SetSize(PANEL_W, PANEL_H)
	self:SetPos(0, 0)

	-- the entity this menu was opened for (set in Setup, read by the entity Draw)
	self.entity = nil

	-- button rows: each {label, uniqueID, color, whitelisted, hover, x, y, w, h}.
	-- populated in Setup. No DButtons — we hit-test ourselves.
	self.buttons = {}
end

-- entity    : the ix_factionterminal the player used
-- factions  : array of faction tables to offer
-- revertName: display name of the faction a Sign Off would return to, or nil
function PANEL:Setup(entity, factions, revertName)
	self.entity = entity
	self.buttons = {}

	local client = LocalPlayer()

	local x = 16
	local w = PANEL_W - 32
	local y = TITLE_H + 10

	-- one flat, faction-colored button per offered faction. Factions the player
	-- isn't whitelisted for stay visible but are dimmed and unclickable.
	for _, faction in ipairs(factions) do
		local whitelisted = client:HasWhitelist(faction.index)
		local color = faction.color or Color(100, 100, 100)

		self.buttons[#self.buttons + 1] = {
			label = L(faction.name) .. (whitelisted and "" or " — Requires Whitelist"),
			uniqueID = faction.uniqueID,
			color = color,
			whitelisted = whitelisted,
			hover = false,
			x = x,
			y = y,
			w = w,
			h = ROW_H,
		}

		y = y + ROW_H + ROW_PAD
	end

	-- Sign Off: return to the stashed citizen life, only if there is one
	if (revertName) then
		self.buttons[#self.buttons + 1] = {
			label = "Sign Off (return to " .. revertName .. ")",
			uniqueID = "__revert__",
			color = Color(45, 45, 45),
			whitelisted = true, -- revert is always allowed once the escrow exists
			hover = false,
			x = x,
			y = PANEL_H - SIGNOFF_H - 12,
			w = w,
			h = SIGNOFF_H,
		}
	end
end

-- Returns the button rect under the panel-local point (x, y), or nil.
function PANEL:GetButtonAt(x, y)
	for _, button in ipairs(self.buttons) do
		if (x >= button.x and x <= button.x + button.w and
			y >= button.y and y <= button.y + button.h) then
			return button
		end
	end

	return nil
end

-- This panel is never drawn by the engine's normal paint pass — it only renders
-- inside the entity's cam.Start3D2D via PaintManual. The flag stops the engine
-- from also painting a stray copy at the panel's screen position each frame.
function PANEL:PaintManual()
	self.paintingManual = true
	self:Paint(self:GetWide(), self:GetTall())
	self.paintingManual = false
end

-- Fires the button if the player may use it (non-whitelisted faction rows are
-- ignored — the guard mirrors the old DButton DoClick no-op).
function PANEL:ClickButton(button)
	if (!button or !button.whitelisted) then
		return
	end

	self:Select(button.uniqueID)
end

function PANEL:Paint(w, h)
	-- never let the engine paint us outside the 2D3D PaintManual pass
	if (!self.paintingManual) then return end

	-- screen bezel / background
	surface.SetDrawColor(20, 20, 24, 245)
	surface.DrawRect(0, 0, w, h)

	surface.SetDrawColor(60, 70, 90, 255)
	surface.DrawRect(0, 0, w, TITLE_H)

	draw.SimpleText("FACTION TERMINAL", "ixMediumFont", w / 2, TITLE_H / 2,
		color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

	-- one row per button; hovered whitelisted buttons brighten
	for _, button in ipairs(self.buttons) do
		local color = button.color
		local mult = button.whitelisted and 1 or 0.35
		local r, g, b = color.r * mult, color.g * mult, color.b * mult

		if (button.whitelisted and button.hover) then
			surface.SetDrawColor(math.min(r + 30, 255), math.min(g + 30, 255), math.min(b + 30, 255), 255)
		else
			surface.SetDrawColor(r, g, b, button.whitelisted and 230 or 150)
		end

		surface.DrawRect(button.x, button.y, button.w, button.h)

		draw.SimpleText(button.label, "ixGenericFont", button.x + 12, button.y + button.h / 2,
			color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
	end
end

-- Sends the selection to the server and closes the menu.
function PANEL:Select(uniqueID)
	local entity = self.entity

	if (!IsValid(entity)) then
		self:Remove()
		return
	end

	net.Start("ixFactionTerminalSelect")
		net.WriteEntity(entity)
		net.WriteString(uniqueID)
	net.SendToServer()

	net.Start("ixFactionTerminalClose")
	net.SendToServer()

	self:Remove()
end

function PANEL:OnRemove()
	ix.gui.factionTerminal = nil
end

vgui.Register("ixFactionTerminal", PANEL, "Panel")
