
local animationTime = 1

-- Helper function to draw the styled panel background
local function DrawStyledBackground(width, height, isFocused)
	-- Limit background to content area only (don't draw over buttons)
	local contentHeight = math.min(height, 500)
	
	-- Background
	surface.SetDrawColor(40, 30, 10, 220)
	surface.DrawRect(0, 0, width, contentHeight)
	
	-- Top yellow bar
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	surface.DrawRect(0, 0, width, 12)
	
	-- Horizontal strips
	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, contentHeight, 80 do
		surface.DrawRect(0, i, width, 40)
	end
	
	-- Animated scanlines
	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(isFocused and 80 or 70, isFocused and 60 or 50, isFocused and 20 or 18, 30)
	for i = 0, contentHeight, 2 do
		surface.DrawRect(0, i + scanlineOffset, width, 1)
	end
	
	-- Screen flicker
	local flickerIntensity = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flickerIntensity, 0, 10))
	surface.DrawRect(0, 0, width, contentHeight)
	
	-- Scan bar
	local scanBarY = (CurTime() * 50) % (contentHeight + 100) - 50
	if scanBarY >= 0 and scanBarY <= contentHeight then
		surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 8)
		surface.DrawRect(0, scanBarY, width, 3)
	end
	
	-- Grain effect
	draw.NoTexture()
	for i = 1, math.floor(width * contentHeight * 0.0003) do
		local grainX = math.random(0, width)
		local grainY = math.random(0, contentHeight)
		local grainAlpha = math.random(3, 8)
		surface.SetDrawColor(255, 230, 150, grainAlpha)
		surface.DrawRect(grainX, grainY, 1, 1)
	end
	
	-- Corner frames (only for content area)
	local cornerSize = 40
	local cornerThick = 3
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	
	surface.DrawRect(0, 0, cornerSize, cornerThick)
	surface.DrawRect(0, 0, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, 0, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, 0, cornerThick, cornerSize)
	surface.DrawRect(0, contentHeight - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(0, contentHeight - cornerSize, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, contentHeight - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, contentHeight - cornerSize, cornerThick, cornerSize)
end

-- Main character creation container
DEFINE_BASECLASS("ixCharMenuPanel")
local PANEL = {}

function PANEL:Init()
	self:SetSize(600, 570)
	self:SetPaintedManually(true)
	
	self:ResetPayload(true)
	
	self.currentStep = "faction" -- "faction" or "customize"
	self.factionButtons = {}
	self.modelButtons = {}
	self.modelPanels = {}
	self.selectedFactionIndex = nil
	self.selectedModel = 1
	self.hoveredFaction = nil
	self.hoveredModel = nil
	self.hoveredButton = nil
	self.lastHoveredItem = nil -- Track last hovered item for sound
	self.nameText = ""
	self.descText = ""
	self.models = {}
	self.isVisible = false
	self.awaitingResponse = false
	
	-- String request panel for name/description input
	self.stringRequestPanel = self:Add("ixStringRequest3D2D")
	self.stringRequestPanel:SetPaintedManually(true)
	self.stringRequestPanel:Hide()
	self.showingStringRequest = false
	
	-- Back button (positioned below content)
	self.backButton = self:Add("ix3D2DButton")
	self.backButton:SetSize(140, 50)
	self.backButton:SetPos(10, 510)
	self.backButton:SetText("BACK")
	self.backButton.Paint = function(panel, w, h)
		if panel.hovered then
			surface.SetDrawColor(80, 60, 20, 220)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			surface.SetDrawColor(233, 184, 81, 30)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(40, 30, 10, 200)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 180)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.backButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		if self.currentStep == "customize" and #self.factionButtons > 1 then
			self.currentStep = "faction"
			self.selectedFactionIndex = nil
		else
			local parent = self:GetParent()
			self:Hide()
			parent.showingCharCreatePanel = false
			parent.mainPanel:Undim()
		end
	end
	
	-- Create button (positioned below content)
	self.createButton = self:Add("ix3D2DButton")
	self.createButton:SetSize(140, 50)
	self.createButton:SetPos(450, 510)
	self.createButton:SetText("CREATE")
	self.createButton.Paint = function(panel, w, h)
		if panel.hovered then
			surface.SetDrawColor(100, 75, 25, 240)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			surface.SetDrawColor(233, 184, 81, 40)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(50, 40, 15, 200)
			surface.DrawRect(0, 0, w, h)
			surface.SetDrawColor(255, 210, 50, 200)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.createButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_affirm.wav")
		self:SendPayload()
	end
	
	self.buttons = {
		self.backButton,
		self.createButton
	}
end

function PANEL:SendPayload()
	if self.awaitingResponse or !self:VerifyProgression() then
		return
	end
	
	self.awaitingResponse = true
	
	timer.Create("ixCharacterCreateTimeout", 10, 1, function()
		if IsValid(self) then
			local parent = self:GetParent()
			
			self.awaitingResponse = false
			
			if IsValid(parent) then
				parent.showingCharCreatePanel = false
				self.isVisible = false
				parent.mainPanel:Undim()
				parent:ShowNotice(3, L("unknownError"))
			end
		end
	end)
	
	self.payload:Prepare()
	
	net.Start("ixCharacterCreate")
	net.WriteUInt(table.Count(self.payload), 8)
	
	for k, v in pairs(self.payload) do
		net.WriteString(k)
		net.WriteType(v)
	end
	
	net.SendToServer()
end

function PANEL:Show()
	self.isVisible = true
	self:ResetPayload()
	self.currentStep = "faction"
	self.selectedFactionIndex = nil
	self.selectedModel = 1
	self.nameText = ""
	self.descText = ""
	
	-- Ensure cursor stays hidden
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	
	-- Add a hook to force cursor hiding every frame
	local self_ref = self
	hook.Add("Think", "ixCharCreate_HideCursor", function()
		if IsValid(self_ref) and self_ref.isVisible then
			vgui.GetWorldPanel():SetCursor("blank")
		else
			hook.Remove("Think", "ixCharCreate_HideCursor")
		end
	end)
	
	-- Clear old model panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}
	
	-- Get whitelisted factions
	self.factionButtons = {}
	for _, faction in SortedPairs(ix.faction.teams) do
		if ix.faction.HasWhitelist(faction.index) then
			table.insert(self.factionButtons, {
				faction = faction,
				factionIndex = faction.index,
				name = L(faction.name)
			})
		end
	end
	
	-- If no whitelisted factions, use default faction
	if #self.factionButtons == 0 then
		for _, faction in SortedPairs(ix.faction.teams) do
			if faction.isDefault then
				table.insert(self.factionButtons, {
					faction = faction,
					factionIndex = faction.index,
					name = L(faction.name)
				})
				break
			end
		end
	end
	
	-- If only one faction, auto-select and skip to customization
	if #self.factionButtons == 1 then
		self.selectedFactionIndex = 1
		local factionIndex = self.factionButtons[1].factionIndex
		local faction = ix.faction.indices[factionIndex]
		local models = faction:GetModels(LocalPlayer())
		self.payload:Set("faction", factionIndex)
		self.payload:Set("model", 1)
		self.models = models
		self.currentStep = "customize"
		self:CreateModelPanels()
	end
end

function PANEL:Hide()
	self.isVisible = false
	self.currentStep = "faction"
	
	-- Remove cursor hiding hook
	hook.Remove("Think", "ixCharCreate_HideCursor")
	
	-- Clean up model panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}
end


function PANEL:IsShowing()
	return self.isVisible
end

function PANEL:ShowStringRequest(title, subtitle, default, callback)
	self.showingStringRequest = true
	self.stringRequestPanel:SetData(title, subtitle, default, callback)
	self.stringRequestPanel:Show()
end

function PANEL:CloseStringRequest()
	surface.PlaySound("ui/hls_ui_scroll_click.wav")
	self.showingStringRequest = false
	self.stringRequestPanel:Hide()
end

function PANEL:ResetPayload(bWithHooks)
	if bWithHooks then
		self.hooks = {}
	end
	
	self.payload = {}
	
	function self.payload.Set(payload, key, value)
		self:SetPayload(key, value)
	end
	
	function self.payload.AddHook(payload, key, callback)
		self:AddPayloadHook(key, callback)
	end
	
	function self.payload.Prepare(payload)
		self.payload.Set = nil
		self.payload.AddHook = nil
		self.payload.Prepare = nil
	end
end

function PANEL:SetPayload(key, value)
	self.payload[key] = value
	self:RunPayloadHook(key, value)
end

function PANEL:AddPayloadHook(key, callback)
	if !self.hooks[key] then
		self.hooks[key] = {}
	end
	
	self.hooks[key][#self.hooks[key] + 1] = callback
end

function PANEL:RunPayloadHook(key, value)
	local hooks = self.hooks[key] or {}
	
	for _, v in ipairs(hooks) do
		v(value)
	end
end

function PANEL:VerifyProgression()
	-- Basic validation
	if !self.payload.faction then
		return false
	end
	
	if !self.payload.name or self.payload.name == "" then
		self:GetParent():ShowNotice(3, "Please enter a character name")
		return false
	end
	
	if !self.payload.description or self.payload.description == "" then
		self:GetParent():ShowNotice(3, "Please enter a character description")
		return false
	end
	
	return true
end

function PANEL:CreateModelPanels()
	-- Clear existing panels
	for _, panel in ipairs(self.modelPanels) do
		if IsValid(panel) then
			panel:Remove()
		end
	end
	self.modelPanels = {}
	
	if !self.models then return end
	
	-- Create spawn icon panels for model previews
	for i = 1, math.min(#self.models, 10) do
		local buttonX = 50 + ((i - 1) % 5) * 100
		local buttonY = 260 + math.floor((i - 1) / 5) * 80
		
		local modelIcon = vgui.Create("SpawnIcon", self)
		modelIcon:SetSize(90, 70)
		modelIcon:SetPos(buttonX, buttonY)
		modelIcon:SetTooltip(false)
		
		-- Get the model path
		local modelPath = self.models[i]
		if istable(modelPath) then
			modelIcon:SetModel(modelPath[1], modelPath[2] or 0, modelPath[3])
		else
			modelIcon:SetModel(modelPath)
		end
		
		-- Remove the label text completely
		modelIcon:SetText("")
		
		modelIcon.index = i
		modelIcon.DoClick = function() end -- Disable default click
		modelIcon.DoRightClick = function() end
		
		-- Force blank cursor always
		modelIcon:SetCursor("blank")
		modelIcon.Think = function(pnl)
			pnl:SetCursor("blank")
		end
		
		-- Add hover and selection effects
		modelIcon.PaintOver = function(pnl, w, h)
			local isSelected = (self.selectedModel == i)
			local isHovered = (self.hoveredModel == i)
			
			-- Dynamic color overlay based on state
			if isSelected then
				-- Bright golden highlight for selected
				surface.SetDrawColor(249, 222, 98, 80)
				surface.DrawRect(0, 0, w, h)
				-- Add inner glow effect
				surface.SetDrawColor(255, 230, 100, 40)
				surface.DrawRect(2, 2, w - 4, h - 4)
			elseif isHovered then
				-- Medium golden highlight for hover
				surface.SetDrawColor(233, 184, 81, 50)
				surface.DrawRect(0, 0, w, h)
			else
				-- Light golden overlay for normal state
				surface.SetDrawColor(255, 200, 100, 15)
				surface.DrawRect(0, 0, w, h)
			end
			
			-- Border
			if isSelected then
				surface.SetDrawColor(233, 184, 81, 255)
				surface.DrawOutlinedRect(0, 0, w, h, 3)
			elseif isHovered then
				surface.SetDrawColor(233, 184, 81, 150)
				surface.DrawOutlinedRect(0, 0, w, h, 2)
			else
				surface.SetDrawColor(233, 184, 81, 100)
				surface.DrawOutlinedRect(0, 0, w, h, 1)
			end
		end
		
		-- Store reference
		table.insert(self.modelPanels, modelIcon)
	end
end

function PANEL:HandleClick(x, y)
	if !self.isVisible then return end
	
	local width, height = self:GetSize()
	
	-- Check button clicks first
	if IsValid(self.backButton) and x >= 10 and x <= 150 and y >= 510 and y <= 560 then
		self.backButton:DoClick()
		return true
	end
	
	if IsValid(self.createButton) and self.currentStep == "customize" and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.createButton:DoClick()
		return true
	end
	
	if self.currentStep == "faction" then
		-- Check faction buttons
		for i, factionData in ipairs(self.factionButtons) do
			local buttonY = 80 + ((i - 1) * 55)
			if x >= 50 and x <= width - 50 and y >= buttonY and y <= buttonY + 50 then
				-- Select faction and move to customize
				surface.PlaySound("ui/hls_ui_sub_menu.wav")
				self.selectedFactionIndex = i
				local factionIndex = factionData.factionIndex
				local faction = ix.faction.indices[factionIndex]
				self.models = faction:GetModels(LocalPlayer())
				self.payload:Set("faction", factionIndex)
				self.payload:Set("model", 1)
				self.currentStep = "customize"
				self.selectedModel = 1
				self:CreateModelPanels()
				return true
			end
		end
		
		
	elseif self.currentStep == "customize" then
		-- Check name field
		if x >= 60 and x <= width - 60 and y >= 95 and y <= 130 then
			surface.PlaySound("ui/hls_ui_scroll_click.wav")
			self:ShowStringRequest(
				"CHARACTER NAME",
				"Enter your character's name:",
				self.nameText,
				function(text)
					self.nameText = text
					self.payload:Set("name", text)
				end,
				ix.config.Get("maxNameLength", 32),
				false
			)
			return true
		end
		
		-- Check description field
		if x >= 60 and x <= width - 60 and y >= 165 and y <= 200 then
			surface.PlaySound("ui/hls_ui_scroll_click.wav")
			self:ShowStringRequest(
				"CHARACTER DESCRIPTION",
				"Enter your character's description:",
				self.descText,
				function(text)
					self.descText = text
					self.payload:Set("description", text)
				end,
				256,
				true
			)
			return true
		end
		
		-- Check model selection boxes
		if self.models then
			for i = 1, math.min(#self.models, 10) do
				local buttonX = 50 + ((i - 1) % 5) * 100
				local buttonY = 260 + math.floor((i - 1) / 5) * 80
				
				if x >= buttonX and x <= buttonX + 90 and y >= buttonY and y <= buttonY + 70 then
					surface.PlaySound("ui/hls_ui_toggle.wav")
					self.selectedModel = i
					self.payload:Set("model", i)
					return true
				end
			end
		end
		
	end
	
	return false
end

function PANEL:UpdateHover(x, y)
	if !self.isVisible then return end
	
	-- Enforce hidden cursor
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	
	local width, height = self:GetSize()
	local previousHovered = self.hoveredFaction or self.hoveredModel
	self.hoveredFaction = nil
	self.hoveredModel = nil
	self.hoveredButton = nil
	
	-- Check button hovers first
	if IsValid(self.backButton) and x >= 10 and x <= 150 and y >= 510 and y <= 560 then
		self.backButton:SetHovered(true)
		if self.lastHoveredItem != "back_button" then
			LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
			self.lastHoveredItem = "back_button"
		end
		return true
	else
		if IsValid(self.backButton) then
			self.backButton:SetHovered(false)
		end
	end
	
	if IsValid(self.createButton) and self.currentStep == "customize" and x >= 450 and x <= 590 and y >= 510 and y <= 560 then
		self.createButton:SetHovered(true)
		if self.lastHoveredItem != "create_button" then
			LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
			self.lastHoveredItem = "create_button"
		end
		return true
	else
		if IsValid(self.createButton) then
			self.createButton:SetHovered(false)
		end
	end
	
	if self.currentStep == "faction" then
		-- Check faction buttons
		for i, factionData in ipairs(self.factionButtons) do
			local buttonY = 80 + ((i - 1) * 55)
			if x >= 50 and x <= width - 50 and y >= buttonY and y <= buttonY + 50 then
				self.hoveredFaction = i
				-- Play sound if hovered item changed
				if self.lastHoveredItem != i then
					LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
					self.lastHoveredItem = i
				end
				return true
			end
		end
		
		
	elseif self.currentStep == "customize" then
		-- Check model selection boxes
		if self.models then
			for i = 1, math.min(#self.models, 10) do
				local buttonX = 50 + ((i - 1) % 5) * 100
				local buttonY = 260 + math.floor((i - 1) / 5) * 80
				
				if x >= buttonX and x <= buttonX + 90 and y >= buttonY and y <= buttonY + 70 then
					self.hoveredModel = i
					-- Play sound if hovered item changed
					if self.lastHoveredItem != "model_" .. i then
						LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
						self.lastHoveredItem = "model_" .. i
					end
					return true
				end
			end
		end
		
	end
	
	-- Reset hover tracking if nothing is hovered
	if !self.hoveredFaction and !self.hoveredModel then
		self.lastHoveredItem = nil
	end
	
	return false
end

function PANEL:Paint(width, height)
	if !self.isVisible then return end
	
	-- Continuously enforce hidden cursor
	self:SetCursor("blank")
	vgui.GetWorldPanel():SetCursor("blank")
	
	-- Character creation panel is focused when showing and string request is not showing
	local parent = self:GetParent()
	local isFocused = self.isVisible and !self.showingStringRequest
	DrawStyledBackground(width, height, isFocused)
	
	if self.currentStep == "faction" then
		-- Title
		draw.SimpleText("SELECT FACTION", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		
		-- Draw faction buttons
		for i, factionData in ipairs(self.factionButtons) do
			local buttonY = 80 + ((i - 1) * 55)
			local isSelected = (self.selectedFactionIndex == i)
			local isHovered = (self.hoveredFaction == i)
			
			-- Button background
			if isSelected then
				surface.SetDrawColor(233, 184, 81, 150)
				surface.DrawRect(50, buttonY, width - 100, 50)
			elseif isHovered then
				surface.SetDrawColor(233, 184, 81, 80)
				surface.DrawRect(50, buttonY, width - 100, 50)
			end
			
			-- Button text
			local textColor = isSelected and Color(255, 255, 255) or (isHovered and Color(255, 230, 150) or Color(200, 180, 130))
			draw.SimpleText(factionData.name, "ixArialMenuButtonFont", width - 60, buttonY + 25, textColor, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
		end
		
	elseif self.currentStep == "customize" then
		-- Title
		draw.SimpleText("CREATE CHARACTER", "ixArialMenuButtonFont", width / 2, 35, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		
		-- Name section
		draw.SimpleText("NAME", "ixArialMenuButtonFont", 60, 80, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local nameBoxColor = Color(0, 0, 0, 100)
		surface.SetDrawColor(nameBoxColor)
		surface.DrawRect(60, 95, width - 120, 35)
		local nameDisplay = self.nameText ~= "" and self.nameText or "Click to enter name"
		draw.SimpleText(nameDisplay, "ixArialMenuButtonFont", 70, 112, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		
		-- Description section
		draw.SimpleText("DESCRIPTION", "ixArialMenuButtonFont", 60, 150, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		local descBoxColor = Color(0, 0, 0, 100)
		surface.SetDrawColor(descBoxColor)
		surface.DrawRect(60, 165, width - 120, 35)
		local descDisplay = self.descText ~= "" and self.descText or "Click to enter description"
		draw.SimpleText(descDisplay, "ixArialMenuButtonFont", 70, 182, Color(255, 255, 255), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		
		-- Models section
		draw.SimpleText("MODELS", "ixArialMenuButtonFont", 60, 230, Color(255, 230, 150), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
		
		-- Draw model spawn icons (effects handled by PaintOver)
		for i, modelIcon in ipairs(self.modelPanels) do
			if IsValid(modelIcon) then
				modelIcon:PaintManual()
			end
		end
	end
	
	-- Render string request panel if showing
	if self.showingStringRequest and IsValid(self.stringRequestPanel) then
		self.stringRequestPanel:PaintManual()
	end
	
	-- Render buttons (outside the styled background)
	if IsValid(self.backButton) then
		self.backButton:PaintManual()
	end
	
	-- Create button only shows in customize step
	if IsValid(self.createButton) and self.currentStep == "customize" then
		self.createButton:PaintManual()
	end
end

vgui.Register("ixCharMenuNew", PANEL, "ixCharMenuPanel")

-- Network handlers (registered once globally)
if !ix.charCreateNetworkSetup then
	ix.charCreateNetworkSetup = true
	
	net.Receive("ixCharacterAuthed", function()
		timer.Remove("ixCharacterCreateTimeout")
		
		local id = net.ReadUInt(32)
		local indices = net.ReadUInt(6)
		local charList = {}
		
		for _ = 1, indices do
			charList[#charList + 1] = net.ReadUInt(32)
		end
		
		ix.characters = charList
		
		-- Get the character menu
		local menu = ix.gui.characterMenu
		if !IsValid(menu) then
			return
		end
		
		local panel = menu.newCharacterPanel
		if IsValid(panel) then
			panel.awaitingResponse = false
			panel:Hide()
		end
		
		menu.showingCharCreatePanel = false
		
		-- Update button visibility (CREATE CHARACTER might be hidden now if at max)
		if IsValid(menu.mainPanel) then
			menu.mainPanel:UpdateReturnButton()
		end
		
		-- Always spawn into the newly created character
		if id then
			net.Start("ixCharacterChoose")
				net.WriteUInt(id, 32)
			net.SendToServer()
		else
			menu.mainPanel:Undim()
			menu:ShowNotice(2, L("charCreated"))
		end
	end)
	
	net.Receive("ixCharacterAuthFailed", function()
		timer.Remove("ixCharacterCreateTimeout")
		
		local fault = net.ReadString()
		local args = net.ReadTable()
		
		-- Get the character menu
		local menu = ix.gui.characterMenu
		if !IsValid(menu) then
			return
		end
		
		local panel = menu.newCharacterPanel
		if IsValid(panel) then
			panel.awaitingResponse = false
			panel:Hide()
		end
		
		menu.showingCharCreatePanel = false
		menu.mainPanel:Undim()
		menu:ShowNotice(3, L(fault, unpack(args)))
	end)
end
