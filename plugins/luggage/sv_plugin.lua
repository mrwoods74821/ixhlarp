local PLUGIN = PLUGIN

function PLUGIN:PlayerTick(client)
	if (!client:Alive()) then return end

	local hasLuggageItem = PLUGIN:HasLuggage(client)
	local hasLuggageSwep = client:HasWeapon("luggage_swep")

	if (hasLuggageItem and !hasLuggageSwep) then
		client:Give("luggage_swep")
		client:SelectWeapon("luggage_swep")
	elseif (!hasLuggageItem and hasLuggageSwep) then
		client:StripWeapon("luggage_swep")
	end
end

function PLUGIN:PlayerSwitchWeapon(client, oldWeapon, newWeapon)
	if (!IsValid(oldWeapon) or !IsValid(newWeapon)) then return end

	if (oldWeapon:GetClass() == "luggage_swep" and newWeapon:GetClass() != "luggage_swep") then
		local character = client:GetCharacter()
		if (!character) then return end

		local inventory = character:GetInventory()
		local item = inventory:HasItem("luggage")
		if (item) then
			item:Transfer(nil, nil, nil, client)
			client:StripWeapon("luggage_swep")
		end
	end
end
