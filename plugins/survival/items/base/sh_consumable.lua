ITEM.name = "Consumable"
ITEM.description = "A consumable item."
ITEM.category = "Consumables"
ITEM.width = 1
ITEM.height = 1
ITEM.hungerRestore = 0
ITEM.thirstRestore = 0
ITEM.sleepRestore = 0
ITEM.useSound = "items/medshot4.wav"

ITEM.functions.Consume = {
	name = "Consume",
	tip = "Consume this item.",
	icon = "icon16/cup.png",
	OnRun = function(item)
		local client = item.player
		local char = client:GetCharacter()
		if (!char) then return false end

		-- Play the consuming sound
		local useSound = item.useSound or "items/medshot4.wav"
		if (istable(useSound)) then
			useSound = useSound[math.random(1, #useSound)]
		end
		if (useSound) then
			client:EmitSound(useSound, 60, 100)
		end

		-- Restore survival attributes
		if (item.hungerRestore and item.hungerRestore != 0) then
			local current = char:GetHunger() or 100
			char:SetHunger(math.Clamp(current + item.hungerRestore, 0, 100))
		end

		if (item.thirstRestore and item.thirstRestore != 0) then
			local current = char:GetThirst() or 100
			char:SetThirst(math.Clamp(current + item.thirstRestore, 0, 100))
		end

		if (item.sleepRestore and item.sleepRestore != 0) then
			local current = char:GetSleep() or 100
			char:SetSleep(math.Clamp(current + item.sleepRestore, 0, 100))
		end

		-- Custom callback
		if (item.OnConsumed) then
			item:OnConsumed(client)
		end

		return true -- Consume and delete the item from inventory
	end,
	OnCanRun = function(item)
		local client = item.player
		return !IsValid(item.entity) and IsValid(client)
	end
}
