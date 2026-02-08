
local animationTime = 1

-- Confirmation Dialog Panel
local CONFIRM = {}

-- Helper function for styled background (matching stringrequest)
local function DrawStyledConfirmBackground(x, y, width, height, isFocused)
	-- Base dark background with golden tint
	surface.SetDrawColor(20, 15, 5, 240)
	surface.DrawRect(x, y, width, height)
	
	-- Golden gradient overlay - use focus color
	surface.SetDrawColor(isFocused and 80 or 60, isFocused and 60 or 45, isFocused and 20 or 15, 180)
	surface.DrawRect(x, y, width, 5)
	
	-- Scanlines effect
	surface.SetDrawColor(255, 200, 100, 5)
	for i = 0, height, 4 do
		surface.DrawRect(x, y + i, width, 1)
	end
	
	-- Subtle flicker effect
	local flicker = math.sin(CurTime() * 2) * 5 + 10
	surface.SetDrawColor(255, 210, 50, flicker)
	surface.DrawRect(x, y, width, height)
	
	-- Grain texture effect
	for i = 1, 20 do
		local grainX = math.random(x, x + width)
		local grainY = math.random(y, y + height)
		surface.SetDrawColor(255, 230, 150, math.random(5, 15))
		surface.DrawRect(grainX, grainY, 1, 1)
	end
	
	-- Corner frames (matching main UI style)
	local frameColor = isFocused and 200 or 150
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, frameColor)
	-- Top-left corner
	surface.DrawRect(x, y, 20, 2)
	surface.DrawRect(x, y, 2, 20)
	-- Top-right corner
	surface.DrawRect(x + width - 20, y, 20, 2)
	surface.DrawRect(x + width - 2, y, 2, 20)
	-- Bottom-left corner
	surface.DrawRect(x, y + height - 2, 20, 2)
	surface.DrawRect(x, y + height - 20, 2, 20)
	-- Bottom-right corner
	surface.DrawRect(x + width - 20, y + height - 2, 20, 2)
	surface.DrawRect(x + width - 2, y + height - 20, 2, 20)
	
	-- Outer golden border
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	surface.DrawOutlinedRect(x, y, width, height, 2)
end

function CONFIRM:Init()
	self:SetSize(500, 200)
	self:Center()
	self:SetPaintedManually(true)
	
	self.characterName = ""
	self.onConfirm = nil
	self.yesButton = {x = 140, y = 140, w = 90, h = 40, hovered = false}
	self.noButton = {x = 270, y = 140, w = 90, h = 40, hovered = false}
	
	self.isVisible = false
	self.lastHoveredConfirmButton = nil -- Track last hovered button for sound
end

function CONFIRM:Show(characterName, onConfirm)
	self.characterName = characterName
	self.onConfirm = onConfirm
	self.isVisible = true
end

function CONFIRM:Hide()
	self.isVisible = false
	self.onConfirm = nil
end

function CONFIRM:IsShowing()
	return self.isVisible
end

function CONFIRM:UpdateHover(x, y)
	if !self.isVisible then return end
	
	-- Adjust coordinates relative to this panel's position
	local panelX, panelY = self:GetPos()
	local localX = x - panelX
	local localY = y - panelY
	
	-- Check YES button hover
	local yesHovered = (
		localX >= self.yesButton.x and 
		localX <= self.yesButton.x + self.yesButton.w and 
		localY >= self.yesButton.y and 
		localY <= self.yesButton.y + self.yesButton.h
	)
	
	-- Check NO button hover
	local noHovered = (
		localX >= self.noButton.x and 
		localX <= self.noButton.x + self.noButton.w and 
		localY >= self.noButton.y and 
		localY <= self.noButton.y + self.noButton.h
	)
	
	-- Play hover sound when changing buttons
	if yesHovered and self.lastHoveredConfirmButton != "yes" then
		surface.PlaySound("ui/hls_ui_rollover.wav")
		self.lastHoveredConfirmButton = "yes"
	elseif noHovered and self.lastHoveredConfirmButton != "no" then
		surface.PlaySound("ui/hls_ui_rollover.wav")
		self.lastHoveredConfirmButton = "no"
	elseif !yesHovered and !noHovered then
		self.lastHoveredConfirmButton = nil
	end
	
	self.yesButton.hovered = yesHovered
	self.noButton.hovered = noHovered
end

function CONFIRM:HandleClick(x, y)
	if !self.isVisible then return false end
	
	-- Adjust coordinates relative to this panel's position
	local panelX, panelY = self:GetPos()
	local localX = x - panelX
	local localY = y - panelY
	
	-- Check YES button
	if localX >= self.yesButton.x and localX <= self.yesButton.x + self.yesButton.w and 
	   localY >= self.yesButton.y and localY <= self.yesButton.y + self.yesButton.h then
		surface.PlaySound("ui/hls_ui_sub_menu.wav")
		if self.onConfirm then
			self.onConfirm()
		end
		self:Hide()
		return true
	end
	
	-- Check NO button
	if localX >= self.noButton.x and localX <= self.noButton.x + self.noButton.w and 
	   localY >= self.noButton.y and localY <= self.noButton.y + self.noButton.h then
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		self:Hide()
		return true
	end
	
	return false
end

function CONFIRM:Paint(width, height)
	if !self.isVisible then return end
	
	-- Draw styled background - confirmation dialog is always focused when visible
	DrawStyledConfirmBackground(0, 0, width, height, true)
	
	-- Title (moved up)
	draw.SimpleText("WARNING", "ixArialMenuButtonFont", width / 2, 40, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- Main message (moved up)
	draw.SimpleText("ARE YOU SURE YOU WANT TO DELETE", "ixArialMediumFont", width / 2, 80, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	draw.SimpleText("THIS CHARACTER?", "ixArialMediumFont", width / 2, 105, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- YES button (golden theme)
	local yesColor = self.yesButton.hovered and Color(233, 184, 81, 150) or Color(40, 30, 10, 200)
	surface.SetDrawColor(yesColor)
	surface.DrawRect(self.yesButton.x, self.yesButton.y, self.yesButton.w, self.yesButton.h)
	surface.SetDrawColor(233, 184, 81, 255)
	surface.DrawOutlinedRect(self.yesButton.x, self.yesButton.y, self.yesButton.w, self.yesButton.h, 2)
	local yesTextColor = self.yesButton.hovered and Color(255, 255, 255) or Color(255, 230, 150)
	draw.SimpleText("YES", "ixArialMediumFont", self.yesButton.x + self.yesButton.w / 2, self.yesButton.y + self.yesButton.h / 2, yesTextColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- NO button (golden theme)
	local noColor = self.noButton.hovered and Color(233, 184, 81, 150) or Color(40, 30, 10, 200)
	surface.SetDrawColor(noColor)
	surface.DrawRect(self.noButton.x, self.noButton.y, self.noButton.w, self.noButton.h)
	surface.SetDrawColor(233, 184, 81, 255)
	surface.DrawOutlinedRect(self.noButton.x, self.noButton.y, self.noButton.w, self.noButton.h, 2)
	local noTextColor = self.noButton.hovered and Color(255, 255, 255) or Color(255, 230, 150)
	draw.SimpleText("NO", "ixArialMediumFont", self.noButton.x + self.noButton.w / 2, self.noButton.y + self.noButton.h / 2, noTextColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("ixDeleteConfirm3D2D", CONFIRM, "EditablePanel")

-- Helper function to draw the styled panel background (same as charcreate)
local function DrawStyledBackground(width, height, isFocused)
	-- Background
	surface.SetDrawColor(40, 30, 10, 220)
	surface.DrawRect(0, 0, width, height)
	
	-- Top yellow bar
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	surface.DrawRect(0, 0, width, 12)
	
	-- Horizontal strips
	surface.SetDrawColor(0, 0, 0, 100)
	for i = 12, height, 80 do
		surface.DrawRect(0, i, width, 40)
	end
	
	-- Animated scanlines
	local scanlineOffset = (CurTime() * 30) % 4
	surface.SetDrawColor(isFocused and 80 or 70, isFocused and 60 or 50, isFocused and 20 or 18, 30)
	for i = 0, height, 2 do
		surface.DrawRect(0, i + scanlineOffset, width, 1)
	end
	
	-- Screen flicker
	local flickerIntensity = math.sin(CurTime() * 8) * 2 + math.random(-1, 1)
	surface.SetDrawColor(60, 45, 15, math.Clamp(flickerIntensity, 0, 10))
	surface.DrawRect(0, 0, width, height)
	
	-- Scan bar
	local scanBarY = (CurTime() * 50) % (height + 100) - 50
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 8)
	surface.DrawRect(0, scanBarY, width, 3)
	
	-- Grain effect
	draw.NoTexture()
	for i = 1, math.floor(width * height * 0.0003) do
		local grainX = math.random(0, width)
		local grainY = math.random(0, height)
		local grainAlpha = math.random(3, 8)
		surface.SetDrawColor(255, 230, 150, grainAlpha)
		surface.DrawRect(grainX, grainY, 1, 1)
	end
	
	-- Corner frames
	local cornerSize = 40
	local cornerThick = 3
	surface.SetDrawColor(isFocused and 249 or 220, isFocused and 222 or 170, isFocused and 98 or 74, 255)
	
	surface.DrawRect(0, 0, cornerSize, cornerThick)
	surface.DrawRect(0, 0, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, 0, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, 0, cornerThick, cornerSize)
	surface.DrawRect(0, height - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(0, height - cornerSize, cornerThick, cornerSize)
	surface.DrawRect(width - cornerSize, height - cornerThick, cornerSize, cornerThick)
	surface.DrawRect(width - cornerThick, height - cornerSize, cornerThick, cornerSize)
end

-- Character list item button
local BUTTON = {}

function BUTTON:Init()
	self.hovered = false
	self.selected = false
	self.character = nil
	self.characterName = ""
	self.characterDesc = ""
	self.textColor = Color(255, 230, 150)
	self.hoverColor = Color(255, 255, 255)
	self.selectedColor = Color(233, 184, 81)
end

function BUTTON:SetCharacter(character)
	self.character = character
	self.characterName = character:GetName()
	self.characterDesc = character:GetDescription() or ""
end

function BUTTON:SetHovered(hovered)
	self.hovered = hovered
end

function BUTTON:SetSelected(selected)
	self.selected = selected
end

function BUTTON:IsSelected()
	return self.selected
end

function BUTTON:Paint(width, height)
	-- Background with vendor-style appearance
	if self.selected then
		-- Selected background - darker with golden tint
		surface.SetDrawColor(80, 60, 20, 200)
		surface.DrawRect(0, 0, width, height)
		
		-- Golden left border for selected
		surface.SetDrawColor(233, 184, 81, 255)
		surface.DrawRect(0, 0, 4, height)
		
		-- Subtle highlight
		surface.SetDrawColor(233, 184, 81, 40)
		surface.DrawRect(4, 0, width - 4, height)
	elseif self.hovered then
		-- Hover background
		surface.SetDrawColor(60, 45, 15, 150)
		surface.DrawRect(0, 0, width, height)
		
		-- Hover border
		surface.SetDrawColor(233, 184, 81, 100)
		surface.DrawRect(0, 0, 2, height)
	else
		-- Normal background
		surface.SetDrawColor(40, 30, 10, 120)
		surface.DrawRect(0, 0, width, height)
	end
	
	-- Bottom separator line
	surface.SetDrawColor(0, 0, 0, 150)
	surface.DrawRect(0, height - 1, width, 1)
	
	-- Character name
	local nameColor = self.selected and self.selectedColor or (self.hovered and self.hoverColor or self.textColor)
	draw.SimpleText(self.characterName, "ixArialMediumFont", 20, 15, nameColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
	
	-- Character description (truncated)
	local descColor = Color(180, 160, 120)
	local descText = string.sub(self.characterDesc, 1, 35)
	if #self.characterDesc > 35 then
		descText = descText .. "..."
	end
	draw.SimpleText(descText, "ixArialSmallFont", 20, height - 20, descColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

vgui.Register("ixCharLoadButton", BUTTON, "DPanel")

-- Main character load panel
DEFINE_BASECLASS("ixCharMenuPanel")
local PANEL = {}

function PANEL:Init()
	self:SetSize(800, 600)
	self:SetPaintedManually(true)
	
	self.isVisible = false
	self.characterButtons = {}
	self.selectedCharacter = nil
	self.hoveredButton = nil
	self.awaitingResponse = false
	
	-- Character list container (left side)
	self.characterList = self:Add("DPanel")
	self.characterList:SetSize(360, 520)
	self.characterList:SetPos(10, 10)
	self.characterList.Paint = function(panel, w, h)
		-- Character list is focused when no confirmation dialog is showing
		local isFocused = self.isVisible and (!IsValid(self.confirmDialog) or !self.confirmDialog:IsShowing())
		DrawStyledBackground(w, h, isFocused)
		
		-- Title bar text - positioned lower
		draw.SimpleText("LOAD CHARACTER", "ixArialSmallTitleFont", w / 2, 45, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	
	-- Scrollable character list
	self.characterScroll = self.characterList:Add("DScrollPanel")
	self.characterScroll:SetSize(340, 435)
	self.characterScroll:SetPos(10, 75)
	
	-- Model preview container (right side)
	self.modelContainer = self:Add("DPanel")
	self.modelContainer:SetSize(410, 520)
	self.modelContainer:SetPos(380, 10)
	self.modelContainer.Paint = function(panel, w, h)
		-- Model container is focused when no confirmation dialog is showing
		local isFocused = self.isVisible and (!IsValid(self.confirmDialog) or !self.confirmDialog:IsShowing())
		DrawStyledBackground(w, h, isFocused)
		
		-- Draw character info if selected
		if self.selectedCharacter then
			local character = self.selectedCharacter
			local name = character:GetName()
			local desc = character:GetDescription() or ""
			local faction = ix.faction.indices[character:GetFaction()]
			local factionName = faction and L(faction.name) or "Unknown"
			
			-- Character name
			draw.SimpleText(name, "ixArialMediumFont", w / 2, 40, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
			
			-- Description (wrapped) - now under name
			local descLines = {}
			local maxWidth = w - 40
			local words = string.Explode(" ", desc)
			local currentLine = ""
			
			for _, word in ipairs(words) do
				local testLine = currentLine == "" and word or (currentLine .. " " .. word)
				surface.SetFont("ixArialSmallFont")
				local testWidth = surface.GetTextSize(testLine)
				
				if testWidth > maxWidth then
					table.insert(descLines, currentLine)
					currentLine = word
				else
					currentLine = testLine
				end
			end
			
			if currentLine != "" then
				table.insert(descLines, currentLine)
			end
			
			-- Draw description lines starting below name
			local descStartY = 75
			local lineCount = 0
			for i, line in ipairs(descLines) do
				if i > 4 then break end -- Max 4 lines
				draw.SimpleText(line, "ixArialSmallFont", w / 2, descStartY + (i - 1) * 18, Color(200, 180, 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
				lineCount = i
			end
			
			-- Faction - positioned right after description
			local factionY = descStartY + (lineCount * 18) + 10 -- 10px spacing after description
			draw.SimpleText(factionName, "ixArialSmallFont", w / 2, factionY, Color(180, 160, 120), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		else
			draw.SimpleText("SELECT A CHARACTER", "ixArialMenuButtonFont", w / 2, h / 2, Color(150, 130, 100), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		end
	end
	
	-- Model preview panel (lowered)
	self.modelPanel = self.modelContainer:Add("DModelPanel")
	self.modelPanel:SetSize(390, 320)
	self.modelPanel:SetPos(10, 110)
	self.modelPanel:SetFOV(45)
	self.modelPanel:SetCamPos(Vector(50, 0, 40))
	self.modelPanel:SetLookAt(Vector(0, 0, 35))
	self.modelPanel.LayoutEntity = function(panel, ent)
		if IsValid(ent) then
			ent:SetAngles(Angle(0, RealTime() * 20, 0))
		end
	end
	self.modelPanel.Paint = function() end -- Transparent background
	
	-- Back button
	self.backButton = self:Add("ix3D2DButton")
	self.backButton:SetSize(140, 50)
	self.backButton:SetPos(10, 540)
	self.backButton:SetText("BACK")
	self.backButton.Paint = function(panel, w, h)
		-- Background with vendor-style
		if panel.hovered then
			surface.SetDrawColor(80, 60, 20, 220)
			surface.DrawRect(0, 0, w, h)
			
			-- Bright golden border when hovered
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			
			-- Inner glow
			surface.SetDrawColor(233, 184, 81, 30)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(40, 30, 10, 200)
			surface.DrawRect(0, 0, w, h)
			
			-- Subtle border
			surface.SetDrawColor(233, 184, 81, 180)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		
		-- Text
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.backButton.DoClick = function()
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		-- Tell parent to close the load panel
		local parent = self:GetParent()
		if IsValid(parent) and parent.CloseCharLoadPanel then
			parent:CloseCharLoadPanel()
		end
	end
	
	-- Continue button
	self.continueButton = self:Add("ix3D2DButton")
	self.continueButton:SetSize(180, 50)
	self.continueButton:SetPos(610, 540)
	self.continueButton:SetText("CONTINUE")
	self.continueButton.Paint = function(panel, w, h)
		-- Background with vendor-style
		if panel.hovered then
			surface.SetDrawColor(100, 75, 25, 240)
			surface.DrawRect(0, 0, w, h)
			
			-- Bright golden border when hovered
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			
			-- Inner glow
			surface.SetDrawColor(233, 184, 81, 40)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(50, 40, 15, 200)
			surface.DrawRect(0, 0, w, h)
			
			-- Subtle border
			surface.SetDrawColor(233, 184, 81, 200)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		
		-- Text
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.continueButton.DoClick = function()
		if self.selectedCharacter and !self.awaitingResponse then
			surface.PlaySound("ui/hls_ui_affirm.wav")
			self.awaitingResponse = true
			
			net.Start("ixCharacterChoose")
				net.WriteUInt(self.selectedCharacter:GetID(), 32)
			net.SendToServer()
			
			-- Close the panel
			local parent = self:GetParent()
			if IsValid(parent) and parent.CloseCharLoadPanel then
				parent:CloseCharLoadPanel()
			end
			
			-- Close the entire menu
			if IsValid(parent) and parent.Close then
				timer.Simple(0.1, function()
					if IsValid(parent) then
						parent:Close()
					end
				end)
			end
		end
	end
	
	-- Delete button
	self.deleteButton = self:Add("ix3D2DButton")
	self.deleteButton:SetSize(140, 50)
	self.deleteButton:SetPos(460, 540)
	self.deleteButton:SetText("DELETE")
	self.deleteButton.Paint = function(panel, w, h)
		-- Background with vendor-style (golden theme)
		if panel.hovered then
			surface.SetDrawColor(80, 60, 20, 220)
			surface.DrawRect(0, 0, w, h)
			
			-- Bright golden border when hovered
			surface.SetDrawColor(233, 184, 81, 255)
			surface.DrawOutlinedRect(0, 0, w, h, 2)
			
			-- Inner glow
			surface.SetDrawColor(233, 184, 81, 30)
			surface.DrawRect(2, 2, w - 4, h - 4)
		else
			surface.SetDrawColor(40, 30, 10, 200)
			surface.DrawRect(0, 0, w, h)
			
			-- Subtle border
			surface.SetDrawColor(233, 184, 81, 180)
			surface.DrawOutlinedRect(0, 0, w, h, 1)
		end
		
		-- Text
		local textColor = panel.hovered and Color(255, 255, 255) or Color(255, 230, 150)
		draw.SimpleText(panel.text, "ixArialMediumFont", w / 2, h / 2, textColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
	self.deleteButton.DoClick = function()
		if self.selectedCharacter and !self.awaitingResponse then
			surface.PlaySound("ui/hls_ui_scroll_click.wav")
			local character = self.selectedCharacter
			
			-- Show confirmation dialog
			if IsValid(self.confirmDialog) then
				self.confirmDialog:Show(character:GetName(), function()
					-- Confirmed - proceed with deletion
					self.awaitingResponse = true
					
					net.Start("ixCharacterDelete")
						net.WriteUInt(character:GetID(), 32)
					net.SendToServer()
					
					-- The framework will call OnCharacterDeleted when the deletion is complete
					-- Reset the awaiting flag after a moment to prevent spam
					timer.Simple(1, function()
						if IsValid(self) then
							self.awaitingResponse = false
						end
					end)
				end)
			end
		end
	end
	
	self.buttons = {
		self.backButton,
		self.continueButton,
		self.deleteButton
	}
	
	-- Confirmation dialog
	self.confirmDialog = self:Add("ixDeleteConfirm3D2D")
	self.confirmDialog:SetSize(500, 200)
	self.confirmDialog:Center()
end

function PANEL:Show()
	self.isVisible = true
	self:PopulateCharacters()
	self.awaitingResponse = false
end

function PANEL:Hide()
	self.isVisible = false
	self.selectedCharacter = nil
	
	-- Hide confirmation dialog if showing
	if IsValid(self.confirmDialog) then
		self.confirmDialog:Hide()
	end
	
	-- Clear model
	if IsValid(self.modelPanel) then
		self.modelPanel:SetModel("")
	end
	
	-- Unhover all buttons
	for _, btn in ipairs(self.buttons) do
		if IsValid(btn) then
			btn:SetHovered(false)
		end
	end
	
	for _, btn in ipairs(self.characterButtons) do
		if IsValid(btn) then
			btn:SetHovered(false)
		end
	end
end

function PANEL:IsShowing()
	return self.isVisible
end

function PANEL:UpdateButtonVisibility()
	-- Hide DELETE and CONTINUE buttons if no characters available
	local hasCharacters = ix.characters and #ix.characters > 0
	
	if IsValid(self.deleteButton) then
		self.deleteButton:SetVisible(hasCharacters)
	end
	
	if IsValid(self.continueButton) then
		self.continueButton:SetVisible(hasCharacters)
	end
end

function PANEL:PopulateCharacters()
	-- Clear existing buttons
	for _, btn in ipairs(self.characterButtons) do
		if IsValid(btn) then
			btn:Remove()
		end
	end
	self.characterButtons = {}
	
	-- Get all characters
	local characters = {}
	for _, id in ipairs(ix.characters or {}) do
		local character = ix.char.loaded[id]
		if character then
			table.insert(characters, character)
		end
	end
	
	-- Update button visibility based on character count
	self:UpdateButtonVisibility()
	
	-- Create buttons for each character
	for i, character in ipairs(characters) do
		local btn = self.characterScroll:Add("ixCharLoadButton")
		btn:SetSize(320, 80)
		btn:Dock(TOP)
		btn:DockMargin(0, 0, 0, 8)
		btn:SetCharacter(character)
		
		btn.DoClick = function()
			surface.PlaySound("ui/hls_ui_toggle.wav")
			self:SelectCharacter(character, btn)
		end
		
		table.insert(self.characterButtons, btn)
	end
	
	-- Auto-select first character if available
	if #self.characterButtons > 0 then
		self:SelectCharacter(characters[1], self.characterButtons[1])
	else
		self.selectedCharacter = nil
		if IsValid(self.modelPanel) then
			self.modelPanel:SetModel("")
		end
	end
end

function PANEL:SelectCharacter(character, button)
	-- Deselect all buttons
	for _, btn in ipairs(self.characterButtons) do
		if IsValid(btn) then
			btn:SetSelected(false)
		end
	end
	
	-- Select this button
	if IsValid(button) then
		button:SetSelected(true)
	end
	
	self.selectedCharacter = character
	
	-- Update model preview
	if IsValid(self.modelPanel) and character then
		self.modelPanel:SetModel(character:GetModel())
		
		-- Set skin
		local ent = self.modelPanel:GetEntity()
		if IsValid(ent) then
			ent:SetSkin(character:GetData("skin", 0))
			
			-- Set bodygroups
			for i = 0, (ent:GetNumBodyGroups() - 1) do
				ent:SetBodygroup(i, 0)
			end
			
			local bodygroups = character:GetData("groups", nil)
			if istable(bodygroups) then
				for k, v in pairs(bodygroups) do
					ent:SetBodygroup(k, v)
				end
			end
		end
	end
end

function PANEL:OnCharacterDeleted(character)
	-- Refresh the character list after deletion
	self:PopulateCharacters()
	
	-- If no characters left, we could optionally notify the parent
	-- The parent character menu will handle showing the create panel if needed
	if #ix.characters == 0 then
		self.selectedCharacter = nil
		if IsValid(self.modelPanel) then
			self.modelPanel:SetModel("")
		end
	end
end

function PANEL:Paint(width, height)
	-- Background is drawn by child panels
end

function PANEL:OnRemove()
	-- Cleanup
end

vgui.Register("ixCharLoad3D2D", PANEL, "ixCharMenuPanel")
