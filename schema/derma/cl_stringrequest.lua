
local PANEL = {}

-- Helper function for styled background (matching the character creation UI)
local function DrawStyledBackground(x, y, width, height, isFocused)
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

function PANEL:Init()
	self:SetSize(450, 180)
	self:SetPos(75, 50) -- Positioned above the character creation fields
	self:SetPaintedManually(true)
	
	self.title = ""
	self.subtitle = ""
	self.default = ""
	self.callback = nil
	self.textEntry = ""
	self.cursorPos = 0
	self.cursorBlink = 0
	self.lastTextLength = 0 -- Track text length for typing sounds
	self.maxLength = 0 -- 0 = no limit
	self.isMultiline = false
	
	self.okButton = {x = 120, y = 120, w = 90, h = 35, hovered = false}
	self.cancelButton = {x = 240, y = 120, w = 90, h = 35, hovered = false}
	self.lastHoveredStringButton = nil -- Track last hovered button for sound
	
	-- Create actual text entry for keyboard input
	self.realTextEntry = self:Add("DTextEntry")
	self.realTextEntry:SetSize(410, 30)
	self.realTextEntry:SetPos(20, 75)
	self.realTextEntry:SetFont("ixArialSmallFont")
	self.realTextEntry:SetTextColor(Color(255, 255, 255))
	self.realTextEntry:SetCursorColor(Color(255, 210, 50))
	self.realTextEntry:SetPaintBackground(true)
	self.realTextEntry:SetDrawBorder(false)
	self.realTextEntry:SetUpdateOnType(true)
	
	self.realTextEntry.Paint = function(entry, w, h)
		-- Custom background
		surface.SetDrawColor(10, 8, 3, 220)
		surface.DrawRect(0, 0, w, h)
		
		-- Border
		surface.SetDrawColor(255, 210, 50, 150)
		surface.DrawOutlinedRect(0, 0, w, h, 1)
		
		-- Draw the default text rendering
		entry:DrawTextEntryText(Color(255, 255, 255), Color(255, 210, 50, 200), Color(255, 255, 255))
	end
	
	self.realTextEntry.OnEnter = function(entry)
		surface.PlaySound("ui/textline_end.wav")
		if self.callback then
			self.callback(entry:GetText())
		end
		self:Close()
	end
	
	self.realTextEntry.OnChange = function(entry)
		local text = entry:GetText()
		
		-- Enforce max length if set (prevent typing beyond limit instead of truncating)
		if self.maxLength > 0 and string.len(text) > self.maxLength then
			-- Revert to previous valid text to prevent cursor jumping
			entry:SetText(self.textEntry)
			entry:SetCaretPos(string.len(self.textEntry))
			return
		end
		
		-- Play typing sound when text is added or removed
		local newLength = string.len(text)
		if newLength != self.lastTextLength then
			local randomSound = math.random(1, 8)
			surface.PlaySound("ui/textline_" .. randomSound .. ".wav")
		end
		self.lastTextLength = newLength
		
		self.textEntry = text
	end
	
	self.realTextEntry:Hide()
end

function PANEL:SetData(title, subtitle, default, callback, maxLength, multiline)
	self.title = title or ""
	self.subtitle = subtitle or ""
	self.textEntry = default or ""
	self.default = default or ""
	self.callback = callback
	self.maxLength = maxLength or 0
	self.isMultiline = multiline or false
	self.cursorPos = string.len(self.textEntry)
	self.lastTextLength = string.len(default or "") -- Reset typing sound tracker
	
	-- Setup the real text entry
	if IsValid(self.realTextEntry) then
		self.realTextEntry:SetMultiline(self.isMultiline)
		self.realTextEntry:SetText(default or "")
		self.realTextEntry:Show()
		self.realTextEntry:RequestFocus()
		self.realTextEntry:SetCaretPos(string.len(default or ""))
		
		-- Adjust size for multiline
		if self.isMultiline then
			self.realTextEntry:SetSize(410, 80)
			self:SetSize(450, 230)
			self.okButton.y = 170
			self.cancelButton.y = 170
		else
			self.realTextEntry:SetSize(410, 30)
			self:SetSize(450, 180)
			self.okButton.y = 120
			self.cancelButton.y = 120
		end
	end
	
	-- Setup keyboard hooks
	self:SetupKeyboardHooks()
end

function PANEL:SetupKeyboardHooks()
	local self_ref = self
	
	-- Hook for blocking game binds
	hook.Add("PlayerBindPress", "ixStringRequest3D2D_Input", function(ply, bind, pressed)
		if !IsValid(self_ref) or !self_ref:IsVisible() then
			hook.Remove("PlayerBindPress", "ixStringRequest3D2D_Input")
			return
		end
		
		-- Allow ESC to close
		if bind == "cancelselect" then
			self_ref:Close()
			return true
		end
		
		return true -- Block all other binds
	end)
end

function PANEL:RemoveKeyboardHooks()
	hook.Remove("PlayerBindPress", "ixStringRequest3D2D_Input")
	
	if IsValid(self.realTextEntry) then
		self.realTextEntry:Hide()
	end
end

function PANEL:UpdateHover(x, y)
	-- Adjust coordinates relative to this panel's position
	local panelX, panelY = self:GetPos()
	local localX = x - panelX
	local localY = y - panelY
	
	-- Check OK button hover
	local okHovered = (
		localX >= self.okButton.x and 
		localX <= self.okButton.x + self.okButton.w and 
		localY >= self.okButton.y and 
		localY <= self.okButton.y + self.okButton.h
	)
	
	-- Check CANCEL button hover
	local cancelHovered = (
		localX >= self.cancelButton.x and 
		localX <= self.cancelButton.x + self.cancelButton.w and 
		localY >= self.cancelButton.y and 
		localY <= self.cancelButton.y + self.cancelButton.h
	)
	
	-- Play hover sound when changing buttons
	if okHovered and self.lastHoveredStringButton != "ok" then
		LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
		self.lastHoveredStringButton = "ok"
	elseif cancelHovered and self.lastHoveredStringButton != "cancel" then
		LocalPlayer():EmitSound("ui/hls_ui_rollover.wav", 75, math.random(100, 101), 0.6)
		self.lastHoveredStringButton = "cancel"
	elseif !okHovered and !cancelHovered then
		self.lastHoveredStringButton = nil
	end
	
	self.okButton.hovered = okHovered
	self.cancelButton.hovered = cancelHovered
end

function PANEL:HandleClick(x, y)
	-- Adjust coordinates relative to this panel's position
	local panelX, panelY = self:GetPos()
	local localX = x - panelX
	local localY = y - panelY
	
	-- Check OK button
	if localX >= self.okButton.x and localX <= self.okButton.x + self.okButton.w and 
	   localY >= self.okButton.y and localY <= self.okButton.y + self.okButton.h then
		surface.PlaySound("ui/textline_end.wav")
		if self.callback then
			self.callback(self.textEntry)
		end
		self:Close()
		return true
	end
	
	-- Check CANCEL button
	if localX >= self.cancelButton.x and localX <= self.cancelButton.x + self.cancelButton.w and 
	   localY >= self.cancelButton.y and localY <= self.cancelButton.y + self.cancelButton.h then
		surface.PlaySound("ui/hls_ui_menu_return.wav")
		self:Close()
		return true
	end
	
	return false
end

function PANEL:OnKeyCodeTyped(keyCode)
	-- Keyboard handled by InputMouseApply hook
	return false
end

function PANEL:Think()
	-- Nothing needed here, keyboard handled by hook
end

function PANEL:Close()
	self:RemoveKeyboardHooks()
	local parent = self:GetParent()
	if IsValid(parent) and parent.CloseStringRequest then
		parent:CloseStringRequest()
	end
end

function PANEL:Paint(width, height)
	-- Draw styled background - string request is always focused when visible
	DrawStyledBackground(0, 0, width, height, true)
	
	-- Title
	draw.SimpleText(self.title, "ixArialMenuButtonFont", width / 2, 25, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- Subtitle
	draw.SimpleText(self.subtitle, "ixArialSmallFont", width / 2, 50, Color(255, 230, 150, 200), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- Manually paint the text entry since parent uses SetPaintedManually
	if IsValid(self.realTextEntry) and self.realTextEntry:IsVisible() then
		self.realTextEntry:PaintManual()
	end
	
	-- OK button
	local okColor = self.okButton.hovered and Color(233, 184, 81, 150) or Color(40, 30, 10, 200)
	surface.SetDrawColor(okColor)
	surface.DrawRect(self.okButton.x, self.okButton.y, self.okButton.w, self.okButton.h)
	surface.SetDrawColor(233, 184, 81, 255)
	surface.DrawOutlinedRect(self.okButton.x, self.okButton.y, self.okButton.w, self.okButton.h, 2)
	draw.SimpleText("OK", "ixArialSmallFont", self.okButton.x + self.okButton.w / 2, self.okButton.y + self.okButton.h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	
	-- CANCEL button
	local cancelColor = self.cancelButton.hovered and Color(233, 184, 81, 150) or Color(40, 30, 10, 200)
	surface.SetDrawColor(cancelColor)
	surface.DrawRect(self.cancelButton.x, self.cancelButton.y, self.cancelButton.w, self.cancelButton.h)
	surface.SetDrawColor(233, 184, 81, 255)
	surface.DrawOutlinedRect(self.cancelButton.x, self.cancelButton.y, self.cancelButton.w, self.cancelButton.h, 2)
	draw.SimpleText("CANCEL", "ixArialSmallFont", self.cancelButton.x + self.cancelButton.w / 2, self.cancelButton.y + self.cancelButton.h / 2, Color(255, 230, 150), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

vgui.Register("ixStringRequest3D2D", PANEL, "EditablePanel")
