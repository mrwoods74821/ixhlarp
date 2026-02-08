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
end

function PANEL:Think()
	if (IsValid(LocalPlayer())) then
		self:BeginIntro()
		self.Think = nil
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
		if (IsValid(channel)) then
			self.musicChannel = channel
		end
	end)

	-- After 13 seconds, play toggle sound and close
	timer.Simple(13, function()
		if (IsValid(self)) then
			surface.PlaySound("ui/hls_ui_toggle.wav")
			
			-- After 2 more seconds (for the toggle sound to finish), close the intro
			timer.Simple(2, function()
				if (IsValid(self)) then
					self:Remove()
				end
			end)
		end
	end)
end

function PANEL:Paint(width, height)
	-- Draw background image
	surface.SetDrawColor(255, 255, 255, 255)
	surface.SetMaterial(self.backgroundMaterial)
	surface.DrawTexturedRect(0, 0, width, height)
end

function PANEL:OnRemove()
	-- Stop music if it's still playing
	if (IsValid(self.musicChannel)) then
		self.musicChannel:Stop()
	end

	-- Clear intro active flag and set intro complete flag
	ix.introActive = false
	ix.introComplete = true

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
