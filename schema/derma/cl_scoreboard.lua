local colors = {
	panel = Color(40, 30, 10, 220),
	header = Color(249, 222, 98, 255),
	text = Color(255, 230, 150),
	textSub = Color(230, 234, 238),
	outline = Color(232, 171, 80, 130)
}

local function DrawHLAPanel(x, y, w, h, accent)
	surface.SetDrawColor(colors.panel)
	surface.DrawRect(x, y, w, h)

	surface.SetDrawColor(colors.header)
	surface.DrawRect(x, y, w, 12)

	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, h, 80 do
		surface.DrawRect(x, y + i, w, 40)
	end

	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(80, 60, 20, 30)
	for i = 0, h, 2 do
		surface.DrawRect(x, y + i + scanlineOffset, w, 1)
	end

	local flicker = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flicker, 0, 10))
	surface.DrawRect(x, y, w, h)

	local scanBarY = (CurTime() * 50) % (h + 100) - 50
	surface.SetDrawColor(249, 222, 98, 8)
	surface.DrawRect(x, y + scanBarY, w, 3)

	local cornerSize = 24
	local cornerThick = 2
	surface.SetDrawColor(colors.header)
	surface.DrawRect(x, y, cornerSize, cornerThick)
	surface.DrawRect(x, y, cornerThick, cornerSize)
	surface.DrawRect(x + w - cornerSize, y, cornerSize, cornerThick)
	surface.DrawRect(x + w - cornerThick, y, cornerThick, cornerSize)
	surface.DrawRect(x, y + h - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(x, y + h - cornerSize, cornerThick, cornerSize)
	surface.DrawRect(x + w - cornerSize, y + h - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(x + w - cornerThick, y + h - cornerSize, cornerThick, cornerSize)

	if (accent) then
		surface.SetDrawColor(colors.header)
		surface.DrawRect(x + w - 2, y + 12, 2, h - 12)
	end
end

local rowPaintFunctions = {
	function(width, height)
		surface.SetDrawColor(0, 0, 0, 110)
		surface.DrawRect(0, 0, width, height)
	end,

	function(width, height)
		surface.SetDrawColor(0, 0, 0, 150)
		surface.DrawRect(0, 0, width, height)
	end
}

-- character icon
-- we can't customize the rendering of ModelImage so we have to do it ourselves
local PANEL = {}
local BODYGROUPS_EMPTY = "000000000"

AccessorFunc(PANEL, "model", "Model", FORCE_STRING)
AccessorFunc(PANEL, "bHidden", "Hidden", FORCE_BOOL)

function PANEL:Init()
	self:SetSize(64, 64)
	self.bodygroups = BODYGROUPS_EMPTY
end

function PANEL:SetModel(model, skin, bodygroups)
	model = model:gsub("\\", "/")

	if (isstring(bodygroups)) then
		if (bodygroups:len() == 9) then
			for i = 1, bodygroups:len() do
				self:SetBodygroup(i, tonumber(bodygroups[i]) or 0)
			end
		else
			self.bodygroups = BODYGROUPS_EMPTY
		end
	end

	self.model = model
	self.skin = skin
	self.path = "materials/spawnicons/" ..
		model:sub(1, #model - 4) .. -- remove extension
		((isnumber(skin) and skin > 0) and ("_skin" .. tostring(skin)) or "") .. -- skin number
		(self.bodygroups != BODYGROUPS_EMPTY and ("_" .. self.bodygroups) or "") .. -- bodygroups
		".png"

	local material = Material(self.path, "smooth")

	-- we don't have a cached spawnicon texture, so we need to forcefully generate one
	if (material:IsError()) then
		self.id = "ixScoreboardIcon" .. self.path
		self.renderer = self:Add("ModelImage")
		self.renderer:SetVisible(false)
		self.renderer:SetModel(model, skin, self.bodygroups)
		self.renderer:RebuildSpawnIcon()

		-- this is the only way to get a callback for generated spawn icons, it's bad but it's only done once
		hook.Add("SpawniconGenerated", self.id, function(lastModel, filePath, modelsLeft)
			filePath = filePath:gsub("\\", "/"):lower()

			if (filePath == self.path) then
				hook.Remove("SpawniconGenerated", self.id)

				self.material = Material(filePath, "smooth")
				self.renderer:Remove()
			end
		end)
	else
		self.material = material
	end
end

function PANEL:SetBodygroup(k, v)
	if (k < 0 or k > 8 or v < 0 or v > 9) then
		return
	end

	self.bodygroups = self.bodygroups:SetChar(k + 1, v)
end

function PANEL:GetModel()
	return self.model or "models/error.mdl"
end

function PANEL:GetSkin()
	return self.skin or 1
end

function PANEL:DoClick()
end

function PANEL:DoRightClick()
end

function PANEL:OnMouseReleased(key)
	if (key == MOUSE_LEFT) then
		self:DoClick()
	elseif (key == MOUSE_RIGHT) then
		self:DoRightClick()
	end
end

function PANEL:Paint(width, height)
	if (!self.material) then
		return
	end

	surface.SetMaterial(self.material)
	surface.SetDrawColor(self.bHidden and color_black or color_white)
	surface.DrawTexturedRect(0, 0, width, height)
end

function PANEL:Remove()
	if (self.id) then
		hook.Remove("SpawniconGenerated", self.id)
	end
end

vgui.Register("ixScoreboardIcon", PANEL, "Panel")

-- player row
PANEL = {}

AccessorFunc(PANEL, "paintFunction", "BackgroundPaintFunction")

function PANEL:Init()
	self:SetTall(64)

	self.icon = self:Add("ixScoreboardIcon")
	self.icon:Dock(LEFT)
	self.icon.DoRightClick = function()
		local client = self.player

		if (!IsValid(client)) then
			return
		end

		local menu = DermaMenu()

		menu:AddOption(L("viewProfile"), function()
			client:ShowProfile()
		end)

		menu:AddOption(L("copySteamID"), function()
			SetClipboardText(client:IsBot() and client:EntIndex() or client:SteamID())
		end)

		hook.Run("PopulateScoreboardPlayerMenu", client, menu)
		menu:Open()
	end

	self.icon:SetHelixTooltip(function(tooltip)
		local client = self.player

		if (IsValid(self) and IsValid(client)) then
			ix.hud.PopulatePlayerTooltip(tooltip, client)
		end
	end)

	self.name = self:Add("DLabel")
	self.name:DockMargin(4, 4, 0, 0)
	self.name:Dock(TOP)
	self.name:SetTextColor(colors.text)
	self.name:SetFont("ixHLATabButtonSmall")

	self.description = self:Add("DLabel")
	self.description:DockMargin(5, 0, 0, 0)
	self.description:Dock(TOP)
	self.description:SetTextColor(colors.textSub)
	self.description:SetFont("ixSmallFont")

	self.paintFunction = rowPaintFunctions[1]
	self.nextThink = CurTime() + 1
end

function PANEL:Update()
	local client = self.player
	local model = client:GetModel()
	local skin = client:GetSkin()
	local name = client:GetName()
	local description = hook.Run("GetCharacterDescription", client) or
		(client:GetCharacter() and client:GetCharacter():GetDescription()) or ""

	local bRecognize = false
	local localCharacter = LocalPlayer():GetCharacter()
	local character = IsValid(self.player) and self.player:GetCharacter()

	if (localCharacter and character) then
		bRecognize = hook.Run("IsCharacterRecognized", localCharacter, character:GetID())
			or hook.Run("IsPlayerRecognized", self.player)
	end

	self.icon:SetHidden(!bRecognize)
	self:SetZPos(bRecognize and 1 or 2)

	-- no easy way to check bodygroups so we'll just set them anyway
	for _, v in pairs(client:GetBodyGroups()) do
		self.icon:SetBodygroup(v.id, client:GetBodygroup(v.id))
	end

	if (self.icon:GetModel() != model or self.icon:GetSkin() != skin) then
		self.icon:SetModel(model, skin)
		self.icon:SetTooltip(nil)
	end

	if (self.name:GetText() != name) then
		self.name:SetText(name)
		self.name:SizeToContents()
	end

	if (self.description:GetText() != description) then
		self.description:SetText(description)
		self.description:SizeToContents()
	end
end

function PANEL:Think()
	if (CurTime() >= self.nextThink) then
		local client = self.player

		if (!IsValid(client) or !client:GetCharacter() or self.character != client:GetCharacter() or self.team != client:Team()) then
			self:Remove()
			self:GetParent():SizeToContents()
		end

		self.nextThink = CurTime() + 1
	end
end

function PANEL:SetPlayer(client)
	self.player = client
	self.team = client:Team()
	self.character = client:GetCharacter()

	self:Update()
end

function PANEL:Paint(width, height)
	self.paintFunction(width, height)
end

vgui.Register("ixScoreboardRow", PANEL, "EditablePanel")

-- faction grouping
PANEL = {}

AccessorFunc(PANEL, "faction", "Faction")

function PANEL:Init()
	self:DockMargin(0, 0, 0, 12)
	self:DockPadding(6, 42, 6, 6)
	self:SetTall(38)

	self.nextThink = 0
end

function PANEL:AddPlayer(client, index)
	if (!IsValid(client) or !client:GetCharacter() or hook.Run("ShouldShowPlayerOnScoreboard", client) == false) then
		return false
	end

	local id = index % 2 == 0 and 1 or 2
	local panel = self:Add("ixScoreboardRow")
	panel:SetPlayer(client)
	panel:Dock(TOP)
	panel:SetZPos(2)
	panel:SetBackgroundPaintFunction(rowPaintFunctions[id])

	self:SizeToContents()
	client.ixScoreboardSlot = panel

	return true
end

function PANEL:SetFaction(faction)
	self:SetText(L(faction.name))

	self.faction = faction
end

function PANEL:Update()
	local faction = self.faction

	if (team.NumPlayers(faction.index) == 0) then
		self:SetVisible(false)
		self:GetParent():InvalidateLayout()
	else
		local bHasPlayers

		for k, v in ipairs(team.GetPlayers(faction.index)) do
			if (!IsValid(v.ixScoreboardSlot)) then
				if (self:AddPlayer(v, k)) then
					bHasPlayers = true
				end
			else
				v.ixScoreboardSlot:Update()
				bHasPlayers = true
			end
		end

		self:SetVisible(bHasPlayers)
	end
end

function PANEL:Paint(width, height)
	surface.SetDrawColor(colors.outline)
	surface.DrawOutlinedRect(0, 0, width, height, 1)

	surface.SetDrawColor(ColorAlpha(colors.header, 110))
	surface.DrawRect(1, 1, width - 2, 30)

	draw.SimpleText(self:GetText() or "", "ixHLATabBody", 8, 16, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

vgui.Register("ixScoreboardFaction", PANEL, "ixCategoryPanel")

-- main scoreboard panel
PANEL = {}

function PANEL:Init()
	if (IsValid(ix.gui.scoreboard)) then
		ix.gui.scoreboard:Remove()
	end

	self:Dock(FILL)
	self:DockMargin(0, 4, 0, 0)
	self:GetCanvas():DockPadding(8, 26, 8, 8)

	self.factions = {}
	self.nextThink = 0

	for i = 1, #ix.faction.indices do
		local faction = ix.faction.indices[i]

		local panel = self:Add("ixScoreboardFaction")
		panel:SetFaction(faction)
		panel:Dock(TOP)

		self.factions[i] = panel
	end

	local vbar = self:GetVBar()
	vbar:SetWide(10)
	vbar.Paint = function(_, width, height)
		surface.SetDrawColor(40, 30, 10, 220)
		surface.DrawRect(0, 0, width, height)
		surface.SetDrawColor(249, 222, 98, 120)
		surface.DrawOutlinedRect(0, 0, width, height, 1)
	end
	vbar.btnUp.Paint = function(_, width, height)
		surface.SetDrawColor(249, 222, 98, 200)
		surface.DrawRect(0, 0, width, height)
	end
	vbar.btnDown.Paint = function(_, width, height)
		surface.SetDrawColor(249, 222, 98, 200)
		surface.DrawRect(0, 0, width, height)
	end
	vbar.btnGrip.Paint = function(_, width, height)
		surface.SetDrawColor(233, 184, 81, 230)
		surface.DrawRect(0, 0, width, height)
		surface.SetDrawColor(255, 230, 150, 180)
		surface.DrawOutlinedRect(0, 0, width, height, 1)
	end

	ix.gui.scoreboard = self
end

function PANEL:Think()
	if (CurTime() >= self.nextThink) then
		for i = 1, #self.factions do
			local factionPanel = self.factions[i]

			factionPanel:Update()
		end

		self.nextThink = CurTime() + 0.5
	end
end

function PANEL:Paint(width, height)
	DrawHLAPanel(0, 0, width, height, true)
end

vgui.Register("ixScoreboard", PANEL, "DScrollPanel")

hook.Add("CreateMenuButtons", "ixScoreboard", function(tabs)
	tabs["scoreboard"] = function(container)
		container:Add("ixScoreboard")
	end
end)
