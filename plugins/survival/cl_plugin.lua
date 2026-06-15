local PLUGIN = PLUGIN

-- Register custom fonts for the sleeping overlay
surface.CreateFont("ixSleepingTitle", {
	font = "dinpro_bold",
	size = ScreenScaleH(48),
	weight = 0,
	antialias = true,
	extended = true
})

surface.CreateFont("ixSleepingSubTitle", {
	font = "dinpro_medium",
	size = ScreenScaleH(16),
	weight = 0,
	antialias = true,
	extended = true
})

local blackColor = Color(0, 0, 0, 0)
local scarySounds = {
	"ambient/voices/playground_memory.wav",
	"ambient/creatures/town_child_scream1.wav",
	"ambient/creatures/town_moan1.wav",
	"ambient/creatures/town_muffled_cry1.wav",
	"ambient/creatures/town_scared_breathing1.wav",
	"ambient/creatures/town_scared_breathing2.wav",
	"ambient/creatures/town_scared_sob1.wav",
	"ambient/creatures/town_scared_sob2.wav"
}

-- Eye-blinking / fading effect for sleep-deprived players
function PLUGIN:HUDPaint()
	local ply = LocalPlayer()
	if (!ply:Alive() or !ply:GetCharacter()) then return end
	
	-- Sleeping overlay (smoothly fades in/out)
	local alpha = self.sleepAlpha or 0
	if (alpha > 0) then
		surface.SetDrawColor(0, 0, 0, alpha)
		surface.DrawRect(0, 0, ScrW(), ScrH())

		local titleColor = Color(120, 120, 120, alpha)
		local subColor = Color(180, 180, 180, alpha)

		draw.SimpleText("SLEEPING", "ixSleepingTitle", ScrW() / 2, ScrH() / 2 - 50, titleColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
		draw.SimpleText("PRESS SPACE TO WAKE UP", "ixSleepingSubTitle", ScrW() / 2, ScrH() / 2 + 50, subColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

		-- If actually sleeping in bed, hide other effects
		if (ply:GetNetVar("isSleeping")) then
			return
		end
	end

	local char = ply:GetCharacter()

	-- FACTION_IRT is not affected by survival mechanics - no blur/blink effects
	if (char:GetFaction() == FACTION_IRT) then return end

	local hunger = char:GetHunger() or 100
	local thirst = char:GetThirst() or 100
	local sleep = char:GetSleep() or 100

	-- Low Hunger: Blurry Screen
	if (hunger < 30) then
		local blurAmount = math.Remap(hunger, 30, 0, 1, 6)
		ix.util.DrawBlurAt(0, 0, ScrW(), ScrH(), blurAmount)
	end

	-- Low Thirst: Blurry Screen
	if (thirst < 30) then
		local blurAmount = math.Remap(thirst, 30, 0, 1, 6)
		ix.util.DrawBlurAt(0, 0, ScrW(), ScrH(), blurAmount)
	end

	-- Low Sleep: Eye-blinking fade synced to yawn sounds
	if (self.blinkStart) then
		local elapsed = CurTime() - self.blinkStart
		local blinkAlpha = 0
		
		if (elapsed < self.blinkFadeIn) then
			blinkAlpha = math.Remap(elapsed, 0, self.blinkFadeIn, 0, 255)
		elseif (elapsed < self.blinkFadeIn + self.blinkHold) then
			blinkAlpha = 255
		elseif (elapsed < self.blinkFadeIn + self.blinkHold + self.blinkFadeOut) then
			blinkAlpha = math.Remap(elapsed, self.blinkFadeIn + self.blinkHold, self.blinkFadeIn + self.blinkHold + self.blinkFadeOut, 255, 0)
		else
			self.blinkStart = nil
			blinkAlpha = 0
		end
		
		if (blinkAlpha > 0) then
			blackColor.a = blinkAlpha
			surface.SetDrawColor(blackColor)
			surface.DrawRect(0, 0, ScrW(), ScrH())
		end
	end
end

-- Block menu/tab/scoreboard keys while sleeping
function PLUGIN:PlayerBindPress(client, bind, pressed)
	if (client:GetNetVar("isSleeping")) then
		local b = string.lower(bind)
		if (string.find(b, "showhelp") or string.find(b, "showscores") or string.find(b, "showteam") or string.find(b, "showspare") or string.find(b, "menu")) then
			return true
		end
	end
end

local sleepMusicTracks = {
	"sound/ixhlarp/misc/hla-classical1.mp3",
	"sound/ixhlarp/misc/hla-classical2.mp3"
}

-- Auditory hallucinations and sleep music management
function PLUGIN:Think()
	local ply = LocalPlayer()
	if (!ply:Alive() or !ply:GetCharacter()) then return end

	local char = ply:GetCharacter()

	-- FACTION_IRT is immune to survival mechanics - no hallucinations
	if (char:GetFaction() == FACTION_IRT) then return end

	local sleep = char:GetSleep() or 100
	local curTime = CurTime()
	
	-- 1. Auditory hallucinations when sleep is exactly 0
	if (sleep == 0) then
		if (curTime >= nextScarySound) then
			nextScarySound = curTime + math.random(15, 45) -- hallucination frequency
			
			local snd = table.Random(scarySounds)
			ply:EmitSound(snd, 45, 100, 1, CHAN_AUTO)
		end
	end

	-- 2. Sleep music and smooth fade management
	local isSleeping = ply:GetNetVar("isSleeping")
	local targetAlpha = isSleeping and 255 or 0
	self.sleepAlpha = math.Approach(self.sleepAlpha or 0, targetAlpha, FrameTime() * 180) -- fades in/out in ~1.4s

	if (isSleeping) then
		-- Start playing music if not already playing or loading
		if (!IsValid(self.sleepMusic) and !self.sleepMusicLoading) then
			self.sleepMusicLoading = true
			
			-- Randomize which track starts first
			if (!self.sleepMusicIndex) then
				self.sleepMusicIndex = math.random(1, #sleepMusicTracks)
			end
			
			local track = sleepMusicTracks[self.sleepMusicIndex]
			
			sound.PlayFile(track, "noplay", function(channel, errorID, errorStr)
				self.sleepMusicLoading = false
				if (IsValid(channel)) then
					self.sleepMusic = channel
					channel:SetVolume(0)
					channel:Play()
				end
			end)
		end
	end

	-- Smooth music fading and track switching
	if (IsValid(self.sleepMusic)) then
		local vol = (self.sleepAlpha / 255) * 0.5
		self.sleepMusic:SetVolume(vol)
		
		-- Check if track finished, then play the next one
		if (self.sleepMusic:GetState() == GMOD_CHANNEL_STOPPED) then
			self.sleepMusic:Stop()
			self.sleepMusic = nil
			-- Advance to next track (loop between 1 and 2)
			self.sleepMusicIndex = (self.sleepMusicIndex % #sleepMusicTracks) + 1
		end
		
		-- Stop music fully when faded out and not sleeping anymore
		if (vol <= 0 and !isSleeping) then
			self.sleepMusic:Stop()
			self.sleepMusic = nil
			self.sleepMusicIndex = nil
		end
	end
end

-- Stop music on plugin reload/unload to avoid orphaned sound channels
function PLUGIN:OnReloaded()
	if (IsValid(self.sleepMusic)) then
		self.sleepMusic:Stop()
		self.sleepMusic = nil
	end
end

-- Synced eye-blink from server-side yawn sounds
net.Receive("ixSleepWarning", function()
	local ply = LocalPlayer()
	if (!IsValid(ply) or !ply:Alive() or !ply:GetCharacter()) then return end

	PLUGIN.blinkStart = CurTime()
	PLUGIN.blinkFadeIn = 0.35
	PLUGIN.blinkHold = 0.15
	PLUGIN.blinkFadeOut = 0.45
end)
