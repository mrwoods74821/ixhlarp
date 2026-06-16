ITEM.name = "Propane Canister"
ITEM.description = "A pressurized canister of propane gas, used to fuel portable stoves."
ITEM.model = "models/props_junk/propanecanister001a.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 1.0
ITEM.category = "Resources"

ITEM.data = {
	fuel = 100
}

function ITEM:GetDescription()
	local desc = self.description
	local fuel = self:GetData("fuel", 100)
	desc = desc .. "\n\nFuel: " .. fuel .. "%"
	if (fuel <= 0) then
		desc = desc .. "\n\nThis canister is empty."
	elseif (fuel <= 20) then
		desc = desc .. "\n\nThe canister is almost empty."
	end
	return desc
end
