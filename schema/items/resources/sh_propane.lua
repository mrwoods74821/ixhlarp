ITEM.name = "Propane Canister"
ITEM.description = "A pressurized canister of propane gas, used to fuel portable stoves."
ITEM.model = "models/props_junk/propanecanister001a.mdl"
ITEM.width = 1
ITEM.height = 2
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

-- Insert into stove
ITEM.functions.Insert = {
	name = "Insert into Stove",
	icon = "icon16/arrow_in.png",
	OnRun = function(item)
		local client = item.player
		local data = {}
		data.start = client:GetShootPos()
		data.endpos = data.start + client:GetAimVector() * 96
		data.filter = client
		local trace = util.TraceLine(data)
		local entity = trace.Entity

		if (IsValid(entity) and entity:GetClass() == "ix_stove") then
			local currentPropane = entity:GetNetVar("propaneItem")
			if (currentPropane) then
				client:Notify("There is already a propane canister in this stove!")
				return false
			end

			local fuel = item:GetData("fuel", 100)
			if (fuel <= 0) then
				client:Notify("This propane canister is empty!")
				return false
			end

			entity:SetNetVar("propaneItem", {
				id = item.id,
				fuel = fuel
			})
			client:Notify("You inserted the propane canister into the stove.")
			return true
		else
			client:Notify("You must be looking at a gas stove to insert this.")
			return false
		end
	end
}
