local PLUGIN = PLUGIN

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

local nextScarySound = 0

-- Eye-blinking / fading effect for sleep-deprived players
function PLUGIN:HUDPaint()
	local ply = LocalPlayer()
	if (!ply:Alive() or !ply:GetCharacter()) then return end
	
	local char = ply:GetCharacter()
	local sleep = char:GetSleep() or 100
	
	if (sleep < 30) then
		local alpha = 0
		if (sleep == 0) then
			-- Constant heavy darkness / unconsciousness (near complete blackness)
			alpha = 245
		else
			-- Slowly blink / fade in and out from black
			local maxAlpha = math.Remap(sleep, 30, 0, 60, 220)
			local sinVal = math.sin(CurTime() * 1.0) -- blink frequency
			alpha = math.max(0, sinVal) * maxAlpha
		end
		
		if (alpha > 0) then
			blackColor.a = alpha
			surface.SetDrawColor(blackColor)
			surface.DrawRect(0, 0, ScrW(), ScrH())
		end
	end
end

-- Auditory hallucinations (scary sounds) when sleep is exactly 0
function PLUGIN:Think()
	local ply = LocalPlayer()
	if (!ply:Alive() or !ply:GetCharacter()) then return end
	
	local char = ply:GetCharacter()
	local sleep = char:GetSleep() or 100
	
	if (sleep == 0) then
		if (CurTime() >= nextScarySound) then
			nextScarySound = CurTime() + math.random(15, 45) -- hallucination frequency
			
			local snd = table.Random(scarySounds)
			ply:EmitSound(snd, 45, 100, 1, CHAN_AUTO)
		end
	end
end
