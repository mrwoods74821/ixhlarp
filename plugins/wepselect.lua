local PLUGIN = PLUGIN

PLUGIN.name = "Weapon Select"
PLUGIN.author = "dayflare"
PLUGIN.description = "Half-Life: Alyx style weapon selection."

if (CLIENT) then
	PLUGIN.index = PLUGIN.index or 1
	PLUGIN.alpha = PLUGIN.alpha or 0
	PLUGIN.alphaDelta = PLUGIN.alphaDelta or PLUGIN.alpha
	PLUGIN.fadeTime = PLUGIN.fadeTime or 0
	PLUGIN.weaponIcons = PLUGIN.weaponIcons or {}

	-- Circle dimensions (matching HL:A)
	local CIRCLE_RADIUS = 200  -- Distance from center to outer weapons
	local CIRCLE_SIZE = 140     -- Base circle diameter
	local SELECTED_SCALE = 1.08 -- Selected weapon is barely larger (very subtle)
	local ARROW_SIZE = 12
	local ARROW_THICKNESS = 3

	function PLUGIN:LoadFonts(font, genericFont)
		surface.CreateFont("ixWeaponAmmoFont", {
			font = "Roboto",
			size = 32,
			weight = 400,
			antialias = true,
			shadow = false
		})
		
		surface.CreateFont("ixWeaponHandsFont", {
			font = "Segoe UI Symbol",
			size = 110,
			weight = 300,
			antialias = true,
			shadow = false
		})
	end

	function PLUGIN:HUDShouldDraw(name)
		if (name == "CHudWeaponSelection") then
			return false
		end
	end

	-- Get fixed weapon position based on weapon type
	-- ix_hands always in center, others in cardinal directions
	function PLUGIN:GetWeaponSlot(weapon, weapons)
		if (!IsValid(weapon)) then return 0 end
		
		-- Hands always in center (slot 0)
		if (weapon:GetClass() == "ix_hands") then
			return 0
		end
		
		-- Assign other weapons to slots 1-4 (top, right, bottom, left)
		local slot = 1
		for i, wep in ipairs(weapons) do
			if (wep == weapon) then
				-- Skip hands when counting
				local count = 0
				for j = 1, i - 1 do
					if (weapons[j]:GetClass() != "ix_hands") then
						count = count + 1
					end
				end
				return (count % 4) + 1
			end
		end
		
		return 1
	end

	-- Get position for weapon slot
	function PLUGIN:GetSlotPosition(slot, centerX, centerY, isSelected)
		local scale = isSelected and SELECTED_SCALE or 1.0
		
		if (slot == 0) then
			-- Center (hands)
			return centerX, centerY, scale
		elseif (slot == 1) then
			-- Top
			return centerX, centerY - CIRCLE_RADIUS, scale
		elseif (slot == 2) then
			-- Right
			return centerX + CIRCLE_RADIUS, centerY, scale
		elseif (slot == 3) then
			-- Bottom
			return centerX, centerY + CIRCLE_RADIUS, scale
		elseif (slot == 4) then
			-- Left
			return centerX - CIRCLE_RADIUS, centerY, scale
		end
		
		return centerX, centerY, scale
	end

	-- Draw a filled circle
	function PLUGIN:DrawCircle(x, y, radius, segments, color)
		local circle = {}
		
		for i = 0, segments do
			local angle = math.rad((i / segments) * 360)
			circle[i + 1] = {
				x = x + math.cos(angle) * radius,
				y = y + math.sin(angle) * radius
			}
		end
		
		draw.NoTexture()
		surface.SetDrawColor(color)
		surface.DrawPoly(circle)
	end

	-- Draw a thin ring outline
	function PLUGIN:DrawRing(x, y, radius, thickness, segments, color)
		draw.NoTexture()
		surface.SetDrawColor(color)
		
		for i = 0, segments - 1 do
			local angle1 = math.rad((i / segments) * 360)
			local angle2 = math.rad(((i + 1) / segments) * 360)
			
			-- Outer points
			local x1_outer = x + math.cos(angle1) * radius
			local y1_outer = y + math.sin(angle1) * radius
			local x2_outer = x + math.cos(angle2) * radius
			local y2_outer = y + math.sin(angle2) * radius
			
			-- Inner points
			local x1_inner = x + math.cos(angle1) * (radius - thickness)
			local y1_inner = y + math.sin(angle1) * (radius - thickness)
			local x2_inner = x + math.cos(angle2) * (radius - thickness)
			local y2_inner = y + math.sin(angle2) * (radius - thickness)
			
			-- Draw quad
			surface.DrawPoly({
				{x = x1_outer, y = y1_outer},
				{x = x2_outer, y = y2_outer},
				{x = x2_inner, y = y2_inner},
				{x = x1_inner, y = y1_inner}
			})
		end
	end

	-- Draw proper radial gradient circle (HL:A style - bright center, dark edges)
	function PLUGIN:DrawGradientCircle(x, y, radius, baseAlpha, isSelected)
		local segments = 64
		
		-- Draw from outside to inside for proper gradient
		local layers = 20
		for i = layers, 1, -1 do
			local layerRadius = radius * (i / layers)
			local progress = i / layers
			
			-- Color gradient: darker at edges, brighter/more saturated in center
			local brightness = math.ease.InQuad(1 - progress)
			local r, g, b, a
			
			if isSelected then
				-- Selected: very subtle brightness increase (barely noticeable)
				r = 80 + brightness * 95    -- 80 to 175
				g = 60 + brightness * 75    -- 60 to 135
				b = 15 + brightness * 35    -- 15 to 50
				a = baseAlpha * (0.3 + brightness * 0.6)
			else
				-- Unselected: darker bronze/brown gradient
				r = 60 + brightness * 90    -- 60 to 150
				g = 45 + brightness * 70    -- 45 to 115
				b = 10 + brightness * 30    -- 10 to 40
				a = baseAlpha * (0.25 + brightness * 0.6)
			end
			
			self:DrawCircle(x, y, layerRadius, segments, Color(r, g, b, a))
		end
	end

	-- Draw double-line chevron arrows (HL:A style)
	function PLUGIN:DrawArrow(x, y, direction, alpha)
		local arrowColor = ColorAlpha(Color(255, 255, 255), alpha * 200)
		
		surface.SetDrawColor(arrowColor)
		draw.NoTexture()
		
		local size = ARROW_SIZE
		local spacing = 8  -- Space between double lines (increased from 5)
		
		if (direction == "up") then
			-- First chevron
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x, y + t, x - size, y + size + t)
				surface.DrawLine(x, y + t, x + size, y + size + t)
			end
			-- Second chevron (below)
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x, y + spacing + t, x - size, y + size + spacing + t)
				surface.DrawLine(x, y + spacing + t, x + size, y + size + spacing + t)
			end
		elseif (direction == "down") then
			-- First chevron
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x, y - t, x - size, y - size - t)
				surface.DrawLine(x, y - t, x + size, y - size - t)
			end
			-- Second chevron (above)
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x, y - spacing - t, x - size, y - size - spacing - t)
				surface.DrawLine(x, y - spacing - t, x + size, y - size - spacing - t)
			end
		elseif (direction == "left") then
			-- First chevron
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x + t, y, x + size + t, y - size)
				surface.DrawLine(x + t, y, x + size + t, y + size)
			end
			-- Second chevron (right)
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x + spacing + t, y, x + size + spacing + t, y - size)
				surface.DrawLine(x + spacing + t, y, x + size + spacing + t, y + size)
			end
		elseif (direction == "right") then
			-- First chevron
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x - t, y, x - size - t, y - size)
				surface.DrawLine(x - t, y, x - size - t, y + size)
			end
			-- Second chevron (left)
			for t = 0, ARROW_THICKNESS - 1 do
				surface.DrawLine(x - spacing - t, y, x - size - spacing - t, y - size)
				surface.DrawLine(x - spacing - t, y, x - size - spacing - t, y + size)
			end
		end
	end

	function PLUGIN:HUDPaint()
		local frameTime = FrameTime()
		self.alphaDelta = Lerp(frameTime * 10, self.alphaDelta, self.alpha)

		local fraction = self.alphaDelta

		if (fraction > 0.01) then
			local centerX, centerY = ScrW() * 0.5, ScrH() * 0.5
			local client = LocalPlayer()
			local weapons = client:GetWeapons()

			if (!weapons[self.index]) then
				self.index = 1
			end

			local selectedWeapon = weapons[self.index]
			
			-- Count non-hands weapons for arrow drawing
			local weaponSlots = {}
			for i = 1, #weapons do
				local weapon = weapons[i]
				if (IsValid(weapon)) then
					local slot = self:GetWeaponSlot(weapon, weapons)
					weaponSlots[slot] = weapon
				end
			end

			-- Draw weapons in their fixed slots
			for i = 1, #weapons do
				local weapon = weapons[i]
				if (!IsValid(weapon)) then continue end

				local slot = self:GetWeaponSlot(weapon, weapons)
				local isSelected = (weapon == selectedWeapon)
				local x, y, scale = self:GetSlotPosition(slot, centerX, centerY, isSelected)
				local isHands = (weapon:GetClass() == "ix_hands")
				local alpha = fraction * 255

				local circleRadius = CIRCLE_SIZE * scale * 0.5

				-- Draw gradient circle background with proper HL:A styling
				self:DrawGradientCircle(x, y, circleRadius, alpha, isSelected)

				-- Draw thin outer ring for all weapons (HL:A style)
				local outerRingColor = isSelected and Color(220, 180, 100) or Color(120, 90, 40)
				local ringOpacity = isSelected and 0.65 or 0.7
				self:DrawRing(x, y, circleRadius + 3, 2, 64, ColorAlpha(outerRingColor, alpha * ringOpacity))

				-- Draw extremely subtle glow for selected weapon only
				if (isSelected) then
					-- Barely visible golden glow outside the thin ring
					local ringColor = Color(200, 170, 100)
					self:DrawCircle(x, y, circleRadius + 5, 64, ColorAlpha(ringColor, alpha * 0.08))
					
					-- Very subtle inner highlight
					self:DrawCircle(x, y, circleRadius - 1, 64, ColorAlpha(Color(220, 200, 140), alpha * 0.12))
				end

				-- Draw weapon spawnicon (pure white)
				if (!isHands) then
					local class = weapon:GetClass()
					
					-- Get or create spawnicon material
					if (!self.weaponIcons[class]) then
						local iconPath = "entities/" .. class .. ".png"
						self.weaponIcons[class] = Material(iconPath, "smooth")
					end
					
					local icon = self.weaponIcons[class]
					if (icon and !icon:IsError()) then
						local iconSize = circleRadius * 1.3
						local iconAlpha = isSelected and (alpha * 0.9) or (alpha * 0.8)
						
						-- Draw spawnicon as pure white
						surface.SetDrawColor(255, 255, 255, iconAlpha)
						surface.SetMaterial(icon)
						surface.DrawTexturedRect(x - iconSize / 2, y - iconSize / 2, iconSize, iconSize)
					end
				else
					-- Draw hand icon for ix_hands (perfectly centered)
					local handAlpha = isSelected and (alpha * 0.88) or (alpha * 0.85)
					
					-- Get text size for perfect centering
					surface.SetFont("ixWeaponHandsFont")
					local textW, textH = surface.GetTextSize("✋")
					local handX = x
					local handY = y - (textH * 0.05)  -- Slight vertical adjustment for visual centering
					
					-- Very subtle glow effect for selected hands
					if (isSelected) then
						draw.SimpleText("✋", "ixWeaponHandsFont", handX, handY, ColorAlpha(Color(255, 255, 255), handAlpha * 0.08), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
					
					draw.SimpleText("✋", "ixWeaponHandsFont", handX, handY, ColorAlpha(Color(255, 255, 255), handAlpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				end

				-- Draw ammo count (not for hands)
				if (!isHands) then
					local clip = weapon:Clip1()
					local reserve = client:GetAmmoCount(weapon:GetPrimaryAmmoType())
					
					if (clip >= 0) then
						local ammoText = string.format("%02d/%d", clip, reserve)
						local ammoY = y + circleRadius + 28
						
						-- Subtle shadow for better readability
						draw.SimpleText(ammoText, "ixWeaponAmmoFont", x + 1, ammoY + 1, ColorAlpha(Color(0, 0, 0), alpha * 0.6), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
						draw.SimpleText(ammoText, "ixWeaponAmmoFont", x, ammoY, ColorAlpha(Color(255, 255, 255), alpha * 0.95), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					end
				end
			end

			-- Draw arrows between circles
			if (#weapons > 1) then
				local arrowDistance = CIRCLE_RADIUS * 0.55  -- Moved closer to outer circles (was 0.45)
				
				-- Up arrow (between center and top weapon)
				if (weaponSlots[1]) then
					self:DrawArrow(centerX, centerY - arrowDistance, "up", fraction)
				end
				
				-- Down arrow (between center and bottom weapon)
				if (weaponSlots[3]) then
					self:DrawArrow(centerX, centerY + arrowDistance, "down", fraction)
				end
				
				-- Left arrow (between center and left weapon)
				if (weaponSlots[4]) then
					self:DrawArrow(centerX - arrowDistance, centerY, "left", fraction)
				end
				
				-- Right arrow (between center and right weapon)
				if (weaponSlots[2]) then
					self:DrawArrow(centerX + arrowDistance, centerY, "right", fraction)
				end
			end

			-- Auto-hide after timeout
			if (self.fadeTime < CurTime() and self.alpha > 0) then
				self.alpha = 0
			end
		end
	end

	function PLUGIN:OnIndexChanged(weapon)
		self.alpha = 1
		self.fadeTime = CurTime() + 3

		if (IsValid(weapon)) then
			-- Play HL:A scroll sound
			LocalPlayer():EmitSound("ui/hls_ui_scroll_click.wav", 75, 100)
		end
	end

	function PLUGIN:PlayerBindPress(client, bind, pressed)
		bind = bind:lower()

		if (!pressed or !bind:find("invprev") and !bind:find("invnext")
		and !bind:find("slot") and !bind:find("attack")) then
			return
		end

		local currentWeapon = client:GetActiveWeapon()
		local bValid = IsValid(currentWeapon)

		if (client:InVehicle() or (bValid and currentWeapon:GetClass() == "weapon_physgun" and client:KeyDown(IN_ATTACK))) then
			return
		end

		local weapons = client:GetWeapons()

		if (bind:find("invprev")) then
			local oldIndex = self.index
			self.index = self.index - 1
			
			-- Wrap around to end if we go below 1
			if (self.index < 1) then
				self.index = #weapons
			end

			if (self.alpha == 0 or oldIndex != self.index) then
				self:OnIndexChanged(weapons[self.index])
			end

			return true
		elseif (bind:find("invnext")) then
			local oldIndex = self.index
			self.index = self.index + 1
			
			-- Wrap around to beginning if we go past the end
			if (self.index > #weapons) then
				self.index = 1
			end

			if (self.alpha == 0 or oldIndex != self.index) then
				self:OnIndexChanged(weapons[self.index])
			end

			return true
		elseif (bind:find("slot")) then
			self.index = math.Clamp(tonumber(bind:match("slot(%d)")) or 1, 1, #weapons)
			self:OnIndexChanged(weapons[self.index])

			return true
		elseif (bind:find("attack") and self.alpha > 0) then
			local weapon = weapons[self.index]

			if (IsValid(weapon)) then
				-- Play HL:A select sound
				LocalPlayer():EmitSound("ui/hls_ui_select.wav", 75, 100)

				input.SelectWeapon(weapon)
				self.alpha = 0
			end

			return true
		end
	end

	function PLUGIN:Think()
		local client = LocalPlayer()
		if (!IsValid(client) or !client:Alive()) then
			self.alpha = 0
		end
	end

	function PLUGIN:ScoreboardShow()
		self.alpha = 0
	end

	function PLUGIN:ShouldPopulateEntityInfo(entity)
		if (self.alpha > 0) then
			return false
		end
	end
	
	-- Clean up cached icons
	function PLUGIN:OnRemove()
		self.weaponIcons = {}
	end
end
