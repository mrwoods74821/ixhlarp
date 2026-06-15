DEFINE_BASECLASS("EditablePanel")

local PANEL = {}

function PANEL:Init()
	if (IsValid(ix.gui.intro)) then
		ix.gui.intro:Remove()
	end

	ix.gui.intro = self

	self:SetSize(ScrW(), ScrH())
	self:SetPos(0, 0)
	self:SetZPos(99999)
	self:MakePopup()

	-- Set flag that intro is currently active (prevents custom cursor)
	ix.introActive = true

	-- Load background image
	self.backgroundMaterial = Material("transcend/transcend-loading.png", "smooth")

	-- State for the Think poll. The intro closes when ix.gui.characterMenu
	-- becomes valid (the authoritative "loaded into server" signal), not on a
	-- fixed timer. maxWaitTime is a safety fallback in case the menu never
	-- appears (e.g. an error during load).
	self.beganIntro = false
	self.loadStartTime = CurTime()
	self.maxWaitTime = 15
end

function PANEL:Think()
	if (!self.beganIntro) then
		if (IsValid(LocalPlayer())) then
			self.beganIntro = true
			self:BeginIntro()
		end
	elseif (IsValid(ix.gui.characterMenu)) then
		-- Loading complete: player has fully loaded into the server.
		-- Close the loading screen immediately instead of waiting on a fixed timer.
		self:Remove()
	elseif (CurTime() - self.loadStartTime > self.maxWaitTime) then
		-- Safety fallback: never keep the loading screen up longer than necessary.
		self:Remove()
	end
end

function PANEL:BeginIntro()
	-- Set intro option to false so it doesn't play again
	local bLoaded = false

	if (ix and ix.option and ix.option.Set) then
		local bSuccess, _ = pcall(ix.option.Set, "showIntro", false)
		bLoaded = bSuccess
	end

	if (!bLoaded) then
		self:Remove()

		if (ix and ix.gui and IsValid(ix.gui.characterMenu)) then
			ix.gui.characterMenu:Remove()
		end

		ErrorNoHalt(
			"[Helix] Something has errored and prevented the framework from loading correctly - check your console for errors!\n")

		return
	end

	self:MoveToFront()
	self:RequestFocus()

	-- Play loading music
	sound.PlayFile("sound/ixhlarp/hla-loading.mp3", "", function(channel, status, error)
		if (!IsValid(channel)) then return end

		-- If the intro was removed while this load was in flight (e.g. the
		-- character menu appeared quickly), don't keep the loading track
		-- playing orphaned underneath the menu music.
		if (!IsValid(self) or self.bRemoved) then
			channel:Stop()
			return
		end

		self.musicChannel = channel
	end)

	-- Record when we started waiting for the character menu. The actual close
	-- is driven by ix.gui.characterMenu becoming valid in Think (as soon as
	-- the player is loaded into the server), not by a fixed timer.
	self.loadStartTime = CurTime()
end

function PANEL:Paint(width, height)
	-- Draw background image
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(self.backgroundMaterial)
	surface.DrawTexturedRect(0, 0, width, height)
end

function PANEL:OnRemove()
	self.bRemoved = true

	-- Stop music if it's still playing
	if (IsValid(self.musicChannel)) then
		self.musicChannel:Stop()
		self.musicChannel = nil
	end

	-- Clear intro active flag and set intro complete flag
	ix.introActive = false
	ix.introComplete = true

	-- Play the "loaded into server" cue. This fires unconditionally on intro
	-- close so the player hears it even on the slow-DB path where the character
	-- menu has not arrived yet when the intro times out (the appear/menu-open
	-- sound is then played by ixCharMenu:Init once the menu is created).
	surface.PlaySound("ui/hls_ui_toggle.wav")

	-- Show character menu and play its sound now that intro is done
	if (IsValid(ix.gui.characterMenu)) then
		ix.gui.characterMenu:PlayMusic()
		surface.PlaySound("ui/hls_ui_appear.wav")
		
		-- Now enable the custom cursor system
		if (ix.gui.characterMenu.EnableCustomCursor) then
			ix.gui.characterMenu:EnableCustomCursor()
		end
	end
end

vgui.Register("ixIntro", PANEL, "EditablePanel")
