ITEM.name = "Consumable"
ITEM.description = "A consumable item."
ITEM.category = "Consumables"
ITEM.width = 1
ITEM.height = 1
ITEM.hungerRestore = 0
ITEM.thirstRestore = 0
ITEM.sleepRestore = 0
ITEM.useSound = "items/medshot4.wav"

function ITEM:OnInstanced(invID, x, y)
	if (self.rotDuration) then
		self:SetData("rotProgress", 0)
	end
end

function ITEM:GetCondition()
	if (!self.rotDuration) then return 100 end
	local progress = self:GetData("rotProgress")
	if (!progress) then
		local start = self:GetData("spawnTime")
		if (start) then
			progress = os.time() - start
		else
			progress = 0
		end
		if (SERVER) then
			self:SetData("rotProgress", progress)
		end
	end
	return math.Clamp((1 - (progress / self.rotDuration)) * 100, 0, 100)
end

if (CLIENT) then
	local conditionLabels = {
		{90, "Fresh", Color(100, 255, 100)},
		{70, "Good", Color(175, 255, 100)},
		{40, "Stale", Color(255, 255, 100)},
		{15, "Spoiling", Color(255, 150, 50)},
		{0, "Rotting", Color(255, 50, 50)}
	}

	function ITEM:PopulateTooltip(tooltip)
		if (!self.rotDuration) then return end

		local condition = self:GetCondition()
		local statusText, statusColor = "Fresh", Color(100, 255, 100)

		for _, v in ipairs(conditionLabels) do
			if (condition >= v[1]) then
				statusText = v[2]
				statusColor = v[3]
				break
			end
		end

		if (self.isLiquid and condition <= 0) then
			statusText = "Rotten"
		end

		local panel = tooltip:AddRowAfter("name", "condition")
		if (IsValid(panel)) then
			panel:SetTextColor(statusColor)
			panel:SetText(string.format("Condition: %s (%d%%)", statusText, math.Round(condition)))
			panel:SizeToContents()
		end

		if (self.isMeat) then
			local isRaw = self:GetData("raw", self.defaultRaw)
			local meatText = isRaw and "Raw" or "Cooked"
			local meatColor = isRaw and Color(200, 150, 150) or Color(220, 200, 100)

			local meatPanel = tooltip:AddRowAfter("condition", "meatState")
			if (IsValid(meatPanel)) then
				meatPanel:SetTextColor(meatColor)
				meatPanel:SetText(string.format("State: %s", meatText))
				meatPanel:SizeToContents()
			end
		end
	end
end

ITEM.functions.Consume = {
	name = "Consume",
	tip = "Consume this item.",
	icon = "icon16/cup.png",
	OnRun = function(item)
		local client = item.player
		local char = client:GetCharacter()
		if (!char) then return false end

		-- Play the consuming sound
		local useSound = item.useSound
		if (istable(useSound)) then
			useSound = useSound[math.random(1, #useSound)]
		end
		if (useSound) then
			client:EmitSound(useSound, 60, 100)
		end

		-- Item use animation
		local animPlugin = ix and ix.plugin and ix.plugin.Get and ix.plugin.Get("animations")
		if (animPlugin and animPlugin.PlayItemAnimation) then
			animPlugin:PlayItemAnimation(client, item, 5)
		end

		-- Restore survival attributes
		local hungerRestore = item.hungerRestore or 0
		local thirstRestore = item.thirstRestore or 0
		local sleepRestore = item.sleepRestore or 0

		-- Raw meat penalty: 50% less hunger restore
		if (item.isMeat) then
			local isRaw = item:GetData("raw", item.defaultRaw)
			if (isRaw) then
				hungerRestore = math.floor(hungerRestore * 0.5)
			end
		end

		if (hungerRestore and hungerRestore != 0) then
			local current = char:GetHunger() or 100
			char:SetHunger(math.Clamp(current + hungerRestore, 0, 100))
		end

		if (thirstRestore and thirstRestore != 0) then
			local current = char:GetThirst() or 100
			char:SetThirst(math.Clamp(current + thirstRestore, 0, 100))
		end

		if (sleepRestore and sleepRestore != 0) then
			local current = char:GetSleep() or 100
			char:SetSleep(math.Clamp(current + sleepRestore, 0, 100))
		end

		-- Custom callback
		if (item.OnConsumed) then
			item:OnConsumed(client)
		end

		hook.Run("PlayerItemConsumed", client, item)

		return true -- Consume and delete the item from inventory
	end,
	OnCanRun = function(item)
		local client = item.player
		return !IsValid(item.entity) and IsValid(client)
	end
}
