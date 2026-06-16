local PLUGIN = PLUGIN

PLUGIN.name = "Anti-Spam"
PLUGIN.author = "dayflare"
PLUGIN.description = "Prevents bunny hopping, flashlight spam, and crouch spam."

ix.config.Add("antiBhop", true, "Whether to prevent bunny hopping by enforcing a cooldown between jumps.", nil, {
	category = "Anti-Spam"
})

ix.config.Add("jumpCooldown", 0.7, "Minimum seconds a player must wait after landing before jumping again.", nil, {
	data = {min = 0, max = 5, decimals = 2}, category = "Anti-Spam"
})

ix.config.Add("antiFlashlightSpam", true, "Whether to prevent flashlight toggle spam.", nil, {
	category = "Anti-Spam"
})

ix.config.Add("flashlightCooldown", 0.75, "Seconds a player must wait between flashlight toggles.", nil, {
	data = {min = 0, max = 5, decimals = 2}, category = "Anti-Spam"
})

ix.config.Add("antiCrouchSpam", true, "Whether to prevent rapid crouch toggling.", nil, {
	category = "Anti-Spam"
})

ix.config.Add("crouchCooldown", 0.4, "Minimum seconds a player must wait between crouch toggles.", nil, {
	data = {min = 0, max = 2, decimals = 2}, category = "Anti-Spam"
})

local bit_band = bit.band
local bit_bor = bit.bor
local bit_bnot = bit.bnot

function PLUGIN:SetupMove(client, mv)
	if (!IsValid(client) or !client:GetCharacter()) then return end
	if (client:GetMoveType() == MOVETYPE_NOCLIP) then return end

	local buttons = mv:GetButtons()

	if (ix.config.Get("antiBhop") and client:OnGround() and !client:InVehicle()
		and bit_band(buttons, IN_JUMP) ~= 0) then
		local now = CurTime()
		local lastJump = client.ixLastJump or 0
		local cooldown = ix.config.Get("jumpCooldown", 1.5)

		if (lastJump + cooldown > now) then
			mv:SetButtons(buttons - IN_JUMP)
		else
			client.ixLastJump = now
		end
	end

	if (ix.config.Get("antiCrouchSpam") and client:OnGround() and !client:InVehicle()) then
		if (client.ixDucking == nil) then
			client.ixDucking = client:Crouching()
		end

		local wantsDuck = bit_band(buttons, IN_DUCK) ~= 0

		if (wantsDuck ~= client.ixDucking) then
			local cooldown = ix.config.Get("crouchCooldown", 0.4)
			if ((client.ixLastCrouchToggle or 0) + cooldown > CurTime()) then
				if (client.ixDucking) then
					mv:SetButtons(bit_bor(buttons, IN_DUCK))
				else
					mv:SetButtons(bit_band(buttons, bit_bnot(IN_DUCK)))
				end
			else
				client.ixDucking = wantsDuck
				client.ixLastCrouchToggle = CurTime()
			end
		end
	end
end

if (SERVER) then
	function PLUGIN:PlayerFlashlight(client, enabled)
		if (!ix.config.Get("antiFlashlightSpam")) then return end
		if (!IsValid(client)) then return end

		local now = CurTime()
		if (client.ixLastFlashlight and now - client.ixLastFlashlight < ix.config.Get("flashlightCooldown", 0.75)) then
			return false
		end

		client.ixLastFlashlight = now
	end
end
