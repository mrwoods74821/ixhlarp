PLUGIN.name = "Stamina"
PLUGIN.author = "Chessnut"
PLUGIN.description = "Adds a stamina system to limit running."

-- luacheck: push ignore 631
ix.config.Add("staminaDrain", 1, "How much stamina to drain per tick (every quarter second). This is calculated before attribute reduction.", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "characters"
})

ix.config.Add("staminaRegeneration", 1.75, "How much stamina to regain per tick (every quarter second).", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "characters"
})

ix.config.Add("staminaCrouchRegeneration", 2, "How much stamina to regain per tick (every quarter second) while crouching.", nil, {
	data = {min = 0, max = 10, decimals = 2},
	category = "characters"
})

ix.config.Add("punchStamina", 10, "How much stamina punches use up.", nil, {
	data = {min = 0, max = 100},
	category = "characters"
})

ix.config.Add("sprintBoostSpeed", 220, "Run speed applied while sprinting with at least sprintBoostThreshold stamina.", nil, {
	data = {min = 0, max = 500},
	category = "characters"
})

ix.config.Add("sprintBoostThreshold", 80, "Minimum stamina (0-100) required to trigger the sprint speed and animation boost.", nil, {
	data = {min = 0, max = 100},
	category = "characters"
})
-- luacheck: pop

-- Weapon hold-types treated as two-handed. Players holding one of these are
-- excluded from the sprint boost. Unarmed players and players using one-handed
-- weapons (pistol, melee, knife, etc.) still qualify.
local TWO_HANDED_HOLDTYPES = {
	smg = true,
	ar2 = true,
	shotgun = true,
	crossbow = true,
	rpg = true,
	physgun = true,
	melee2 = true,
}

local SPRINT_BOOST_SEQUENCE = "sprint_all"

local function CalcStaminaChange(client)
	local character = client:GetCharacter()

	if (!character or client:GetMoveType() == MOVETYPE_NOCLIP) then
		return 0
	end

	local walkSpeed = ix.config.Get("walkSpeed")
	local maxAttributes = ix.config.Get("maxAttributes", 100)
	local offset

	if (client:KeyDown(IN_SPEED) and client:GetVelocity():LengthSqr() >= (walkSpeed * walkSpeed) and client:OnGround()) then
		-- characters could have attribute values greater than max if the config was changed
		offset = -ix.config.Get("staminaDrain", 1) + math.min(character:GetAttribute("end", 0), maxAttributes) / 100
	else
		offset = client:Crouching() and ix.config.Get("staminaCrouchRegeneration", 2) or ix.config.Get("staminaRegeneration", 1.75)
	end

	offset = hook.Run("AdjustStaminaOffset", client, offset) or offset

	if (CLIENT) then
		return offset -- for the client we need to return the estimated stamina change
	else
		local current = client:GetLocalVar("stm", 0)
		local value = math.Clamp(current + offset, 0, 100)

		if (current != value) then
			client:SetLocalVar("stm", value)

			if (value == 0 and !client:GetNetVar("brth", false)) then
				client:SetNetVar("brth", true)

				character:UpdateAttrib("end", 0.1)
				character:UpdateAttrib("stm", 0.01)

				hook.Run("PlayerStaminaLost", client)
			elseif (value >= 50 and client:GetNetVar("brth", false)) then
				client:SetNetVar("brth", nil)

				hook.Run("PlayerStaminaGained", client)
			end
		end
	end
end

-- Determines whether the player qualifies for the high-stamina sprint boost:
-- sprinting on the ground, not exhausted, above the stamina threshold, and not
-- holding a two-handed weapon. Shared between SetupMove (speed) and
-- TranslateActivity (animation) so both realms stay in sync.
local function CanSprintBoost(client)
	if (client:GetNetVar("brth", false)) then return false end
	if (!client:KeyDown(IN_SPEED) or !client:OnGround()) then return false end

	local walkSpeed = ix.config.Get("walkSpeed")
	if (client:GetVelocity():LengthSqr() < (walkSpeed * walkSpeed)) then return false end

	local weapon = client:GetActiveWeapon()
	if (IsValid(weapon) and weapon:GetClass() != "ix_hands") then
		local holdType = weapon:GetHoldType()
		if (TWO_HANDED_HOLDTYPES[holdType]) then return false end
	end

	if (hook.Run("CanSprintBoost", client) == false) then return false end

	return client:GetLocalVar("stm", 0) >= ix.config.Get("sprintBoostThreshold", 80)
end

-- Restore the player's run speed to whatever it was before the boost kicked in.
-- Called when leaving the boost state, when exhausted, and on loadout cleanup.
local function ClearSprintBoost(client)
	if (client.ixSprintBoosting) then
		client:SetRunSpeed(client.ixSprintBaseRun or ix.config.Get("runSpeed"))
		client.ixSprintBoosting = nil
		client.ixSprintBaseRun = nil
	end
end

-- mv:SetMaxClientSpeed only raises the cap — the engine still wishes
-- GetRunSpeed(), so the player never goes faster. We must actually call
-- SetRunSpeed(220) to raise the wish speed. State-tracked so SetRunSpeed is
-- only called on enter/exit, not every move tick.
function PLUGIN:SetupMove(client, mv, cmd)
	if (client:GetNetVar("brth", false)) then
		ClearSprintBoost(client)
		mv:SetMaxClientSpeed(client:GetWalkSpeed())
		return
	end

	if (CanSprintBoost(client)) then
		if (!client.ixSprintBoosting) then
			client.ixSprintBaseRun = client:GetRunSpeed()
			client:SetRunSpeed(ix.config.Get("sprintBoostSpeed", 220))
			client.ixSprintBoosting = true
		end
	else
		ClearSprintBoost(client)
	end
end

-- Swap the run animation for sprint_all while the boost is active. The
-- animations plugin (loaded earlier, alphabetically) returns non-nil for
-- IRT/CPF/VORT factions, which stops Helix from calling us — so we only ever
-- run for other factions and can't conflict with it. We still check
-- forcedSequence (the same NetVar the animations plugin uses) so we don't
-- clobber transitions, gestures, or item-interaction sequences.
-- The `return act` is critical — without it Helix's GM:TranslateActivity runs
-- afterwards and overwrites our CalcSeqOverride.
function PLUGIN:TranslateActivity(client, act)
	if (act != ACT_MP_RUN) then return end
	if (client:GetNetVar("forcedSequence")) then return end
	if (client:InVehicle() or client:GetMoveType() == MOVETYPE_NOCLIP) then return end
	if (!CanSprintBoost(client)) then return end

	local seqId = client:LookupSequence(SPRINT_BOOST_SEQUENCE)
	if (seqId and seqId > 0) then
		client.CalcSeqOverride = seqId
		return act
	end
end

if (SERVER) then
	function PLUGIN:PostPlayerLoadout(client)
		ClearSprintBoost(client)

		local uniqueID = "ixStam" .. client:SteamID()

		timer.Create(uniqueID, 0.25, 0, function()
			if (!IsValid(client)) then
				timer.Remove(uniqueID)
				return
			end

			CalcStaminaChange(client)
		end)
	end

	function PLUGIN:CharacterPreSave(character)
		local client = character:GetPlayer()

		if (IsValid(client)) then
			character:SetData("stamina", client:GetLocalVar("stm", 0))
		end
	end

	function PLUGIN:PlayerLoadedCharacter(client, character)
		timer.Simple(0.25, function()
			client:SetLocalVar("stm", character:GetData("stamina", 100))
		end)
	end

	local playerMeta = FindMetaTable("Player")

	function playerMeta:RestoreStamina(amount)
		local current = self:GetLocalVar("stm", 0)
		local value = math.Clamp(current + amount, 0, 100)

		self:SetLocalVar("stm", value)
	end

	function playerMeta:ConsumeStamina(amount)
		local current = self:GetLocalVar("stm", 0)
		local value = math.Clamp(current - amount, 0, 100)

		self:SetLocalVar("stm", value)
	end

else

	local predictedStamina = 100
	local displayStamina = 100
	local barAlpha = 0
	local BAR_FADE_SPEED = 600

	function PLUGIN:Think()
		local offset = CalcStaminaChange(LocalPlayer())
		-- the server check it every 0.25 sec, here we check it every [FrameTime()] seconds
		offset = math.Remap(FrameTime(), 0, 0.25, 0, offset)

		if (offset != 0) then
			predictedStamina = math.Clamp(predictedStamina + offset, 0, 100)
		end

		-- Exponential low-pass: absorbs per-frame jitter (momentary velocity
		-- dips flipping the offset sign, FrameTime variance, prediction snaps)
		-- so the bar glides instead of stuttering. ~100ms time constant.
		displayStamina = Lerp(math.Clamp(FrameTime() * 10, 0, 1), displayStamina, predictedStamina)

		local ply = LocalPlayer()
		if (IsValid(ply) and ply:Alive() and ply:GetCharacter()) then
			-- Visible while running (draining) or regenerating, but not once
			-- topped off. Hidden at idle/full.
			local walkSpeed = ix.config.Get("walkSpeed")
			local isRunning = ply:KeyDown(IN_SPEED) and ply:GetVelocity():LengthSqr() >= (walkSpeed * walkSpeed) and ply:OnGround()
			local isRegenerating = offset > 0 and displayStamina < 99.5
			barAlpha = math.Approach(barAlpha, (isRunning or isRegenerating) and 255 or 0, FrameTime() * BAR_FADE_SPEED)
		end
	end

	function PLUGIN:OnLocalVarSet(key, var)
		if (key != "stm") then return end

		if (math.abs(predictedStamina - var) > 5) then
			predictedStamina = var
		end

		-- Snap the smoothed display on large jumps (spawn, character switch)
		-- so the bar doesn't slowly lerp across its full range.
		if (math.abs(displayStamina - var) > 20) then
			displayStamina = var
		end
	end

	-- Bottom-centered stamina bar. Styled after the survival plugin's bars
	-- (rounded pill track + 150-alpha fill) but horizontal, and the fill is
	-- centered so it contracts toward the middle as stamina depletes and grows
	-- outward symmetrically as it regenerates.
	local STAMINA_BAR_COLOR = Color(130, 130, 130)

	function PLUGIN:HUDPaint()
		if (barAlpha <= 0) then return end

		local ply = LocalPlayer()
		if (!IsValid(ply) or !ply:Alive() or !ply:GetCharacter()) then return end

		local barWidth = ScreenScale(120)
		local barHeight = ScreenScale(4)
		local barMargin = ScreenScale(16)

		local centerX = ScrW() * 0.5
		local trackY = ScrH() - barMargin - barHeight
		local cornerRadius = math.max(1, barHeight * 0.5)

		local trackAlpha = (100 / 255) * barAlpha
		local fillAlpha = (150 / 255) * barAlpha

		draw.RoundedBox(cornerRadius, centerX - barWidth * 0.5, trackY, barWidth, barHeight, Color(15, 15, 15, trackAlpha))

		local fillWidth = barWidth * (math.Clamp(displayStamina, 0, 100) / 100)
		if (fillWidth > 0) then
			draw.RoundedBox(cornerRadius, centerX - fillWidth * 0.5, trackY, fillWidth, barHeight, ColorAlpha(STAMINA_BAR_COLOR, fillAlpha))
		end
	end

	ix.bar.Add(function()
		return displayStamina / 100
	end, Color(200, 200, 40), nil, "stm")
end
