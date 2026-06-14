local PLUGIN = PLUGIN

PLUGIN.name = "Survival"
PLUGIN.author = "dayflare"
PLUGIN.description = "Immersive and realistic survival mechanics: hunger, thirst, and sleep deprivation."

-- Register character variables for persistent survival attributes
ix.char.RegisterVar("hunger", {
	field = "hunger",
	fieldType = ix.type.number,
	default = 100,
	bNoDisplay = true
})

ix.char.RegisterVar("thirst", {
	field = "thirst",
	fieldType = ix.type.number,
	default = 100,
	bNoDisplay = true
})

ix.char.RegisterVar("sleep", {
	field = "sleep",
	fieldType = ix.type.number,
	default = 100,
	bNoDisplay = true
})

-- Survival configuration options
ix.config.Add("hungerLossRate", 0.25, "How much hunger is lost per survival tick (every 30 seconds).", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "Survival"
})

ix.config.Add("thirstLossRate", 0.35, "How much thirst is lost per survival tick (every 30 seconds).", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "Survival"
})

ix.config.Add("sleepLossRate", 0.15, "How much sleep is lost per survival tick (every 30 seconds).", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "Survival"
})

ix.config.Add("sleepRestoreRate", 6.5, "How much sleep is restored per survival tick (every 30 seconds) while resting in bed.", nil, {
	data = {min = 0, max = 50, decimals = 1},
	category = "Survival"
})

-- Status hooks for UI status labels mapping values to descriptive labels
function PLUGIN:GetHungerText(ply)
	local char = ply:GetCharacter()
	if (!char) then return end
	local hunger = char:GetHunger() or 100
	
	if (hunger >= 90) then
		return "Sated", Color(200, 180, 100)
	elseif (hunger >= 60) then
		return "Well Fed", Color(180, 160, 90)
	elseif (hunger >= 30) then
		return "Hungry", Color(160, 120, 60)
	elseif (hunger >= 10) then
		return "Starving", Color(200, 80, 50)
	else
		return "Near Starvation", Color(255, 0, 0)
	end
end

function PLUGIN:GetThirstText(ply)
	local char = ply:GetCharacter()
	if (!char) then return end
	local thirst = char:GetThirst() or 100
	
	if (thirst >= 90) then
		return "Hydrated", Color(140, 180, 200)
	elseif (thirst >= 60) then
		return "Mildly Thirsty", Color(120, 160, 180)
	elseif (thirst >= 30) then
		return "Thirsty", Color(100, 130, 160)
	elseif (thirst >= 10) then
		return "Dehydrated", Color(200, 100, 100)
	else
		return "Near Dehydration", Color(255, 0, 0)
	end
end

function PLUGIN:GetSleepText(ply)
	local char = ply:GetCharacter()
	if (!char) then return end
	local sleep = char:GetSleep() or 100
	
	if (sleep >= 90) then
		return "Rested", Color(120, 100, 180)
	elseif (sleep >= 60) then
		return "Awake", Color(110, 90, 160)
	elseif (sleep >= 30) then
		return "Tired", Color(90, 70, 140)
	elseif (sleep >= 10) then
		return "Exhausted", Color(150, 60, 120)
	else
		return "Deprived", Color(255, 0, 0)
	end
end

ix.util.Include("sv_plugin.lua")
ix.util.Include("cl_plugin.lua")
ix.util.Include("sh_items.lua")

function PLUGIN:UpdateAnimation(ply, velocity, maxseqgroundspeed)
	if (ply:GetNetVar("isSleeping") and IsValid(ply:GetNetVar("sleepBed"))) then
		local bed = ply:GetNetVar("sleepBed")
		local angles = bed:GetAngles()
		local model = string.lower(bed:GetModel() or "")
		if (string.find(model, "survival_mattress")) then
			angles.y = angles.y + 90
		elseif (string.find(model, "bed.mdl")) then
			angles.y = angles.y - 90
		end
		ply:SetRenderAngles(angles)
		
		-- Reset pose parameters so the body/head doesn't twist when looking around
		ply:SetPoseParameter("aim_yaw", 0)
		ply:SetPoseParameter("aim_pitch", 0)
		ply:SetPoseParameter("head_yaw", 0)
		ply:SetPoseParameter("head_pitch", 0)
		ply:SetPoseParameter("move_yaw", 0)
		return true
	end
end
