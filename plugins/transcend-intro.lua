--[[
	Transcend Intro Plugin
	
	Displays a cinematic intro sequence when creating a new character.
	
	Sequence:
	1. Initial wait (10 seconds) + Opening message (7 seconds)
	2. 1 second gap + Character information display (10.5 seconds) + 5 second delay
	3. Transcend logo (2s fade in + 6s hold + 3s fade out) then background fades (7+ seconds)
	
	Total duration: ~51.5+ seconds (waits for complete fade-out)
	
	Features:
	- Custom background image (transcend/transcend_intro.png)
	- Subtle dust-like particle effects using black glow sprites (fully visible)
	- 25 particles that fade in/out smoothly and move slowly in random directions
	- Smooth fade transitions
	- Sound integration (hla-intro.mp3 and hla-intro2.mp3)
	- Typewriter-style text animation with typing sounds (ui/textline_1-8.wav)
	- Logo fades out first, then background continues to fade
	- Fullscreen panel covers the world naturally during intro
	- Triggers immediately on character creation for seamless immersion
	- Ensures complete fade-out before ending
]]--

local PLUGIN = PLUGIN

PLUGIN.name = "Transcend Intro"
PLUGIN.description = "Displays an intro sequence when creating a new character."
PLUGIN.author = "dayflare"
PLUGIN.schema = "Any"

-- Store which characters have seen the intro (shared across client/server)
PLUGIN.seenIntro = PLUGIN.seenIntro or {}

-- Plugin loaded message
hook.Add("InitPostEntity", "ixTranscendIntroLoaded", function()
	print("[Transcend Intro] Plugin loaded successfully!")
end)

if SERVER then
	util.AddNetworkString("ixTranscendIntro")
	
	-- Trigger intro when character is created
	function PLUGIN:OnCharacterCreated(client, character)
		print("[Transcend Intro] OnCharacterCreated fired for " .. character:GetName())
		
		-- Mark this character as having seen intro
		PLUGIN.seenIntro[character:GetID()] = true
		
		-- Send intro to client immediately
		if IsValid(client) and character then
			print("[Transcend Intro] Sending intro to client for " .. character:GetName())
			
			net.Start("ixTranscendIntro")
			net.WriteUInt(character:GetID(), 32)
			net.WriteString(character:GetName())
			net.WriteString(ix.faction.indices[character:GetFaction()].name)
			net.WriteUInt(character:GetFaction(), 8)
			net.Send(client)
		end
	end
else -- CLIENT
	-- Font definitions
	surface.CreateFont("ixTranscendIntroTitle", {
		font = "Arial",
		size = 72,
		weight = 400,
		antialias = true,
		shadow = false
	})
	
	surface.CreateFont("ixTranscendIntroText", {
		font = "Arial",
		size = 48,
		weight = 400,
		antialias = true,
		shadow = false
	})
	
	surface.CreateFont("ixTranscendIntroTextBold", {
		font = "Arial",
		size = 48,
		weight = 700,
		antialias = true,
		shadow = false
	})
	
	surface.CreateFont("ixTranscendIntroSmall", {
		font = "Arial",
		size = 38,
		weight = 300,
		antialias = true,
		shadow = false
	})
	
	surface.CreateFont("ixTranscendIntroSmallBold", {
		font = "Arial",
		size = 38,
		weight = 700,
		antialias = true,
		shadow = false
	})

	local PANEL = {}

	function PANEL:Init()
		self:SetSize(ScrW(), ScrH())
		self:SetPos(0, 0)
		self:MakePopup()
		self:SetKeyboardInputEnabled(false)
		self:SetMouseInputEnabled(false)
		
		self.stage = 1
		self.alpha = 0
		self.stageStartTime = CurTime()
		self.logoAlpha = 0
		self.textAlpha = 0
		self.backgroundAlpha = 255  -- Start fully visible, will fade out at end
		
		-- Load background image
		self.backgroundMat = Material("transcend/transcend_intro.png", "smooth")
		
		-- Load particle sprite (non-additive for black particles)
		self.particleSprite = Material("particle/particle_smokegrenade")
		
		-- Play intro sound
		surface.PlaySound("ixhlarp/hla-intro.mp3")
		
		-- Particle effect data (floating dust particles)
		self.particles = {}
		for i = 1, 25 do
			local startAlpha = (i <= 12) and math.random(200, 255) or 0 -- Half start visible
			table.insert(self.particles, {
				x = math.random(0, ScrW()),
				y = math.random(0, ScrH()),
				vx = math.Rand(-15, 15), -- Horizontal velocity
				vy = math.Rand(-15, 15), -- Vertical velocity
				size = math.random(12, 24), -- Sprite size (larger for visibility)
				alpha = startAlpha,
				targetAlpha = math.random(200, 255), -- Fully visible
				fadeState = (startAlpha > 0) and "hold" or "in",
				fadeTimer = 0,
				fadeInDuration = math.Rand(1.5, 3), -- Time to fade in
				holdDuration = math.Rand(3, 6), -- Time to stay visible
				fadeOutDuration = math.Rand(1.5, 3) -- Time to fade out
			})
		end
		
		-- Set global flag to prevent rendering
		LocalPlayer().ixPlayingIntro = true
	end

	function PANEL:SetCharacterData(characterID, name, factionName, factionID)
		self.characterID = characterID
		self.characterName = name
		self.factionName = factionName
		
		-- Determine occupation and affiliation based on faction
		-- Check if FACTION_CITIZEN exists, otherwise use ID 1 as fallback
		local citizenFaction = FACTION_CITIZEN or 1
		
		if factionID == citizenFaction then
			-- Change affiliation for citizens
			self.factionName = "Civic Populace"
			
			-- Random occupation for citizens just arriving in City 17
			local occupations = {
				"Awaiting Station Processing",
				"Pending Civil Assignment",
				"Transit Station Holding",
				"Relocation Queue",
				"Station Registration Processing",
				"Arrival Processing"
			}
			self.occupation = occupations[math.random(#occupations)]
		elseif factionName then
			-- Use faction name for non-citizen factions
			self.occupation = factionName
		else
			self.occupation = "Unknown"
		end
		
		-- Initialize typing animation variables
		self.labelAlpha = 0
		self.typingStarted = false
		self.typeIndex = {subject = 0, affiliation = 0, occupation = 0}
		self.typeSpeed = 0.09 -- seconds per character (balanced speed)
		self.nextTypeTime = 0
		self.currentTypingField = "subject"
		self.fieldPauseTime = 1.0 -- 1 second pause between fields
	end

	function PANEL:Think()
		local currentTime = CurTime()
		local elapsed = currentTime - self.stageStartTime
		
		-- Stage 1: Initial wait + Opening message (17 seconds total)
		if self.stage == 1 then
			if elapsed < 10 then
				-- Initial wait (10 seconds) - black screen with particles
				self.textAlpha = 0
			elseif elapsed < 11 then
				-- Fade in (1 second)
				self.textAlpha = math.Approach(self.textAlpha, 255, FrameTime() * 255)
			elseif elapsed < 16 then
				-- Hold (5 seconds)
				self.textAlpha = 255
			elseif elapsed < 17 then
				-- Fade out (1 second)
				self.textAlpha = math.Approach(self.textAlpha, 0, FrameTime() * 255)
			else
				-- Move to stage 2 after 2 second gap (handled in stage 2)
				self.stage = 2
				self.stageStartTime = currentTime
				self.textAlpha = 0
			end
		
		-- Stage 2: 1 second gap + Character information + 5 second delay (16.5 seconds total)
		elseif self.stage == 2 then
			-- Play intro2 sound at 10.5 seconds into this stage (6 seconds before logo appears)
			if elapsed >= 10.5 and not self.soundPlayed then
				surface.PlaySound("ixhlarp/hla-intro2.mp3")
				self.soundPlayed = true
			end
			
			if elapsed < 1 then
				-- 1 second gap after Stage 1
				self.labelAlpha = 0
				self.textAlpha = 0
			elseif elapsed < 1.5 then
				-- Fade in labels only (0.5 seconds)
				self.labelAlpha = math.Approach(self.labelAlpha, 255, FrameTime() * 510)
				self.textAlpha = 0
			elseif elapsed < 11 then
				-- Labels fully visible, start typing animation
				self.labelAlpha = 255
				
				-- Initialize typing animation on first frame
				if not self.typingStarted then
					self.typingStarted = true
					self.nextTypeTime = currentTime + self.typeSpeed
				end
				
				-- Type out characters
				if currentTime >= self.nextTypeTime then
					local nameLen = string.len(self.characterName or "")
					local factionLen = string.len(self.factionName or "")
					local occupationLen = string.len(self.occupation or "")
					
					-- Type subject field
					if self.currentTypingField == "subject" and self.typeIndex.subject < nameLen then
						self.typeIndex.subject = self.typeIndex.subject + 1
						self.nextTypeTime = currentTime + self.typeSpeed
						
						-- Play random typing sound
						local soundNum = math.random(1, 8)
						surface.PlaySound("ui/textline_" .. soundNum .. ".wav")
					-- Check if subject is complete and needs to pause before affiliation
					elseif self.currentTypingField == "subject" and self.typeIndex.subject >= nameLen then
						self.currentTypingField = "affiliation"
						self.nextTypeTime = currentTime + self.fieldPauseTime -- 1 second pause
					-- Type affiliation field
					elseif self.currentTypingField == "affiliation" and self.typeIndex.affiliation < factionLen then
						self.typeIndex.affiliation = self.typeIndex.affiliation + 1
						self.nextTypeTime = currentTime + self.typeSpeed
						
						-- Play random typing sound
						local soundNum = math.random(1, 8)
						surface.PlaySound("ui/textline_" .. soundNum .. ".wav")
					-- Check if affiliation is complete and needs to pause before occupation
					elseif self.currentTypingField == "affiliation" and self.typeIndex.affiliation >= factionLen then
						self.currentTypingField = "occupation"
						self.nextTypeTime = currentTime + self.fieldPauseTime -- 1 second pause
					-- Type occupation field
					elseif self.currentTypingField == "occupation" and self.typeIndex.occupation < occupationLen then
						self.typeIndex.occupation = self.typeIndex.occupation + 1
						self.nextTypeTime = currentTime + self.typeSpeed
						
						-- Play random typing sound
						local soundNum = math.random(1, 8)
						surface.PlaySound("ui/textline_" .. soundNum .. ".wav")
					end
				end
				
				self.textAlpha = 255
			elseif elapsed < 11.5 then
				-- Fade out (0.5 seconds)
				self.labelAlpha = math.Approach(self.labelAlpha, 0, FrameTime() * 510)
				self.textAlpha = math.Approach(self.textAlpha, 0, FrameTime() * 510)
			elseif elapsed < 16.5 then
				-- 5 second gap before Stage 3 (extended delay)
				self.labelAlpha = 0
				self.textAlpha = 0
			else
				-- Move to stage 3
				self.stage = 3
				self.stageStartTime = currentTime
				self.labelAlpha = 0
				self.textAlpha = 0
			end
		
		-- Stage 3: Transcend logo (18+ seconds - waits for fade to complete)
		elseif self.stage == 3 then
			if elapsed < 2 then
				-- Fade in logo (2 seconds)
				self.logoAlpha = math.Approach(self.logoAlpha, 255, FrameTime() * 127.5)
			elseif elapsed < 8 then
				-- Hold logo at full opacity (6 seconds)
				self.logoAlpha = 255
			elseif elapsed < 11 then
				-- Fade out logo (3 seconds)
				self.logoAlpha = math.Approach(self.logoAlpha, 0, FrameTime() * 85)
			elseif elapsed >= 11 then
				-- Logo is gone, now fade out background (7+ seconds for smooth transition)
				self.logoAlpha = 0
				self.backgroundAlpha = math.Approach(self.backgroundAlpha, 0, FrameTime() * 36.4)
				
				-- Only remove when fade is completely done
				if self.backgroundAlpha == 0 then
					self:Remove()
				end
			end
		end
		
		-- Update particles (floating dust effect with fade in/out)
		for _, particle in ipairs(self.particles) do
			-- Update position with slow movement
			particle.x = particle.x + particle.vx * FrameTime()
			particle.y = particle.y + particle.vy * FrameTime()
			
			-- Wrap around screen edges
			if particle.x < -50 then
				particle.x = ScrW() + 50
			elseif particle.x > ScrW() + 50 then
				particle.x = -50
			end
			
			if particle.y < -50 then
				particle.y = ScrH() + 50
			elseif particle.y > ScrH() + 50 then
				particle.y = -50
			end
			
			-- Update fade state
			particle.fadeTimer = particle.fadeTimer + FrameTime()
			
			if particle.fadeState == "in" then
				-- Fade in
				particle.alpha = math.Approach(particle.alpha, particle.targetAlpha, FrameTime() * (particle.targetAlpha / particle.fadeInDuration))
				
				if particle.fadeTimer >= particle.fadeInDuration then
					particle.fadeState = "hold"
					particle.fadeTimer = 0
				end
			elseif particle.fadeState == "hold" then
				-- Hold at target alpha
				particle.alpha = particle.targetAlpha
				
				if particle.fadeTimer >= particle.holdDuration then
					particle.fadeState = "out"
					particle.fadeTimer = 0
				end
			elseif particle.fadeState == "out" then
				-- Fade out
				particle.alpha = math.Approach(particle.alpha, 0, FrameTime() * (particle.targetAlpha / particle.fadeOutDuration))
				
				if particle.fadeTimer >= particle.fadeOutDuration then
					-- Reset particle at new random position
					particle.x = math.random(0, ScrW())
					particle.y = math.random(0, ScrH())
					particle.vx = math.Rand(-15, 15)
					particle.vy = math.Rand(-15, 15)
					particle.targetAlpha = math.random(200, 255)
					particle.fadeState = "in"
					particle.fadeTimer = 0
					particle.fadeInDuration = math.Rand(1.5, 3)
					particle.holdDuration = math.Rand(3, 6)
					particle.fadeOutDuration = math.Rand(1.5, 3)
				end
			end
		end
	end

	function PANEL:Paint(w, h)
		-- Draw background image with alpha
		if self.backgroundMat and not self.backgroundMat:IsError() then
			surface.SetDrawColor(255, 255, 255, self.backgroundAlpha)
			surface.SetMaterial(self.backgroundMat)
			surface.DrawTexturedRect(0, 0, w, h)
		else
			-- Fallback to black background if image doesn't load
			surface.SetDrawColor(0, 0, 0, self.backgroundAlpha)
			surface.DrawRect(0, 0, w, h)
		end
		
		-- Draw floating dust particles using particle sprite
		-- Particles fade with background
		surface.SetMaterial(self.particleSprite)
		for _, particle in ipairs(self.particles) do
			local particleAlpha = math.min(particle.alpha, self.backgroundAlpha)
			-- Black particles
			surface.SetDrawColor(0, 0, 0, particleAlpha)
			surface.DrawTexturedRect(particle.x - particle.size / 2, particle.y - particle.size / 2, particle.size, particle.size)
		end
		
		-- Stage 1: Opening message
		if self.stage == 1 then
			local textColor = Color(80, 80, 80) -- Darker text for white background
			
			-- First line: "It is six years before the Uprising,"
			-- Calculate positions for mixed regular/bold text
			surface.SetFont("ixTranscendIntroText")
			local beforeUprisingWidth = surface.GetTextSize("It is six years before the ")
			surface.SetFont("ixTranscendIntroTextBold")
			local uprisingWidth = surface.GetTextSize("Uprising")
			surface.SetFont("ixTranscendIntroText")
			local commaWidth = surface.GetTextSize(",")
			
			local line1TotalWidth = beforeUprisingWidth + uprisingWidth + commaWidth
			local line1StartX = (w - line1TotalWidth) / 2
			
			draw.SimpleText(
				"It is six years before the ",
				"ixTranscendIntroText",
				line1StartX,
				h / 2 - 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
			
			draw.SimpleText(
				"Uprising",
				"ixTranscendIntroTextBold",
				line1StartX + beforeUprisingWidth,
				h / 2 - 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
			
			draw.SimpleText(
				",",
				"ixTranscendIntroText",
				line1StartX + beforeUprisingWidth + uprisingWidth,
				h / 2 - 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
			
			-- Second line: "and the collapse of the Citadel."
			surface.SetFont("ixTranscendIntroText")
			local beforeCitadelWidth = surface.GetTextSize("and the collapse of the ")
			surface.SetFont("ixTranscendIntroTextBold")
			local citadelWidth = surface.GetTextSize("Citadel")
			surface.SetFont("ixTranscendIntroText")
			local periodWidth = surface.GetTextSize(".")
			
			local line2TotalWidth = beforeCitadelWidth + citadelWidth + periodWidth
			local line2StartX = (w - line2TotalWidth) / 2
			
			draw.SimpleText(
				"and the collapse of the ",
				"ixTranscendIntroText",
				line2StartX,
				h / 2 + 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
			
			draw.SimpleText(
				"Citadel",
				"ixTranscendIntroTextBold",
				line2StartX + beforeCitadelWidth,
				h / 2 + 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
			
			draw.SimpleText(
				".",
				"ixTranscendIntroText",
				line2StartX + beforeCitadelWidth + citadelWidth,
				h / 2 + 40,
				ColorAlpha(textColor, self.textAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_CENTER
			)
		
		-- Stage 2: Character information
		elseif self.stage == 2 then
			local yStart = h / 2 - 110
			local lineHeight = 75
			local labelColor = Color(80, 80, 80) -- Darker text for white background
			local valueColor = Color(40, 40, 40) -- Even darker for values
			
			-- Get typed portions of text
			local typedName = string.sub(self.characterName or "", 1, self.typeIndex.subject)
			local typedFaction = string.sub(self.factionName or "", 1, self.typeIndex.affiliation)
			local typedOccupation = string.sub(self.occupation or "", 1, self.typeIndex.occupation)
			
			-- Calculate widths for all lines (with full text to center the block)
			local subjectLabel = "SUBJECT:  "
			local affiliationLabel = "AFFILIATION:  "
			local occupationLabel = "CURRENT ASSIGNMENT:  "
			
			surface.SetFont("ixTranscendIntroSmallBold")
			local subjectLabelWidth = surface.GetTextSize(subjectLabel)
			local affiliationLabelWidth = surface.GetTextSize(affiliationLabel)
			local occupationLabelWidth = surface.GetTextSize(occupationLabel)
			
			surface.SetFont("ixTranscendIntroSmall")
			local subjectValueWidth = surface.GetTextSize(self.characterName or "")
			local affiliationValueWidth = surface.GetTextSize(self.factionName or "")
			local occupationValueWidth = surface.GetTextSize(self.occupation or "")
			
			-- Calculate total widths for each line
			local subjectTotalWidth = subjectLabelWidth + subjectValueWidth
			local affiliationTotalWidth = affiliationLabelWidth + affiliationValueWidth
			local occupationTotalWidth = occupationLabelWidth + occupationValueWidth
			
			-- Find the longest line to center the block
			local maxWidth = math.max(subjectTotalWidth, affiliationTotalWidth, occupationTotalWidth)
			local blockStartX = (w - maxWidth) / 2
			
			-- Subject line
			draw.SimpleText(
				subjectLabel,
				"ixTranscendIntroSmallBold",
				blockStartX,
				yStart,
				ColorAlpha(labelColor, self.labelAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_TOP
			)
			
			if self.typingStarted and self.typeIndex.subject > 0 then
				draw.SimpleText(
					typedName,
					"ixTranscendIntroSmall",
					blockStartX + subjectLabelWidth,
					yStart,
					ColorAlpha(valueColor, self.textAlpha),
					TEXT_ALIGN_LEFT,
					TEXT_ALIGN_TOP
				)
			end
			
			-- Affiliation line
			draw.SimpleText(
				affiliationLabel,
				"ixTranscendIntroSmallBold",
				blockStartX,
				yStart + lineHeight,
				ColorAlpha(labelColor, self.labelAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_TOP
			)
			
			if self.typingStarted and self.typeIndex.affiliation > 0 then
				draw.SimpleText(
					typedFaction,
					"ixTranscendIntroSmall",
					blockStartX + affiliationLabelWidth,
					yStart + lineHeight,
					ColorAlpha(valueColor, self.textAlpha),
					TEXT_ALIGN_LEFT,
					TEXT_ALIGN_TOP
				)
			end
			
			-- Current Assignment line
			draw.SimpleText(
				occupationLabel,
				"ixTranscendIntroSmallBold",
				blockStartX,
				yStart + lineHeight * 2,
				ColorAlpha(labelColor, self.labelAlpha),
				TEXT_ALIGN_LEFT,
				TEXT_ALIGN_TOP
			)
			
			if self.typingStarted and self.typeIndex.occupation > 0 then
				draw.SimpleText(
					typedOccupation,
					"ixTranscendIntroSmall",
					blockStartX + occupationLabelWidth,
					yStart + lineHeight * 2,
					ColorAlpha(valueColor, self.textAlpha),
					TEXT_ALIGN_LEFT,
					TEXT_ALIGN_TOP
				)
			end
		
		-- Stage 3: Transcend logo
		elseif self.stage == 3 then
			-- Draw logo in black
			local logoMat = Material("transcend/transcend-title.png", "smooth")
			if logoMat and not logoMat:IsError() then
				-- Scale logo (60% of original size for bigger text compatibility)
				local logoWidth = 1152  -- 60% of 1920
				local logoHeight = 211  -- 60% of 352
				local logoX = (w - logoWidth) / 2
				local logoY = (h - logoHeight) / 2
				
				-- Render logo in black
				surface.SetDrawColor(0, 0, 0, self.logoAlpha)
				surface.SetMaterial(logoMat)
				surface.DrawTexturedRect(logoX, logoY, logoWidth, logoHeight)
			else
				-- Fallback text if logo doesn't load
				draw.SimpleText(
					"TRANSCEND",
					"ixTranscendIntroTitle",
					w / 2,
					h / 2,
					ColorAlpha(Color(40, 40, 40), self.logoAlpha),
					TEXT_ALIGN_CENTER,
					TEXT_ALIGN_CENTER
				)
			end
		end
	end

	function PANEL:OnRemove()
		-- Clear intro flag
		if IsValid(LocalPlayer()) then
			LocalPlayer().ixPlayingIntro = nil
		end
		
		-- Don't stop sounds - let them play out naturally
	end
	
	-- Prevent HUD from drawing during intro
	function PLUGIN:HUDShouldDraw(element)
		if LocalPlayer().ixPlayingIntro then
			return false
		end
	end
	
	-- Override the schema's static camera during intro
	function PLUGIN:CalcView(client, origin, angles, fov)
		if client.ixPlayingIntro then
			-- Return nil to use default player camera
			return
		end
	end

	vgui.Register("ixTranscendIntro", PANEL, "EditablePanel")
	
	-- Store reference to intro panel
	local currentIntro = nil

	-- Network receiver for intro trigger
	net.Receive("ixTranscendIntro", function()
		local characterID = net.ReadUInt(32)
		local characterName = net.ReadString()
		local factionName = net.ReadString()
		local factionID = net.ReadUInt(8)
		
		print("[Transcend Intro] Client received intro trigger for: " .. characterName)
		
		-- Close character menu if open
		if IsValid(ix.gui.characterMenu) then
			ix.gui.characterMenu:Close()
			print("[Transcend Intro] Closed character menu")
		end
		
		-- Create intro panel immediately
		print("[Transcend Intro] Creating intro panel")
		local intro = vgui.Create("ixTranscendIntro")
		if IsValid(intro) then
			intro:SetCharacterData(characterID, characterName, factionName, factionID)
			currentIntro = intro
			print("[Transcend Intro] Intro panel created successfully")
		else
			print("[Transcend Intro] ERROR: Failed to create intro panel!")
		end
	end)
	
	-- Hook to detect when character menu opens (player returns to main menu)
	function PLUGIN:CharacterMenuCreated(panel)
		-- If intro is playing, close it and stop sounds (only in this case)
		if IsValid(currentIntro) then
			print("[Transcend Intro] Character menu opened, closing intro and stopping sounds")
			-- Stop sounds when user manually returns to menu
			LocalPlayer():StopSound("ixhlarp/hla-intro.mp3")
			LocalPlayer():StopSound("ixhlarp/hla-intro2.mp3")
			currentIntro:Remove()
			currentIntro = nil
		end
	end
end