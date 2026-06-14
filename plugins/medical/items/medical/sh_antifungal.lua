local ITEM = ITEM

ITEM.name = "Antifungal Pills"
ITEM.description = "A bottle of antifungal medication. Used to treat and neutralize spore-related infections. The treatment takes time to fully take effect."
ITEM.model = "models/synapse/misc_props/synapse_medicine_bottles_2.mdl"
ITEM.width = 1
ITEM.height = 1
ITEM.category = "Medical"
ITEM.noBusiness = true
ITEM.isMedical = true

function ITEM:GetDescription()
	local desc = self.description
	local doses = self:GetData("doses", 3)
	desc = desc .. "\n\nDoses remaining: " .. doses
	return desc
end

ITEM.functions.Consume = {
	name = "Consume",
	tip = "Take one dose of antifungal medication.",
	icon = "icon16/pill.png",
	OnRun = function(item)
		local client = item.player
		if (!IsValid(client)) then return false end

		local buffsPlugin = ix and ix.plugin and ix.plugin.Get and ix.plugin.Get("buffs")
		if (!buffsPlugin or !buffsPlugin:HasBuff(client, "spores")) then
			client:Notify("You don't have any spore infection to treat.")
			return false
		end

		-- Play pill sound and trigger animation
		client:EmitSound("foley/inventory/inv_pills.wav", 60, 100)

		local animPlugin = ix and ix.plugin and ix.plugin.Get and ix.plugin.Get("animations")
		if (animPlugin and animPlugin.PlayItemAnimation) then
			animPlugin:PlayItemAnimation(client, item, 5)
		end

		-- Start treatment
		local existingTreatment = client:GetNW2Float("sporeTreatment", 0)
		local newTreatment = CurTime() + 60

		if (existingTreatment > CurTime()) then
			newTreatment = existingTreatment + 30
		end

		client:SetNW2Float("sporeTreatment", newTreatment)
		client:EmitSound("items/suitchargeok1.wav", 60, 100)
		client:Notify("You have taken antifungal medication. The treatment will take effect in 60 seconds.")

		-- Decrement doses
		local doses = item:GetData("doses", 3)
		doses = doses - 1
		item:SetData("doses", doses)

		if (doses <= 0) then
			return true -- Remove item
		end

		return false -- Keep item
	end,
	OnCanRun = function(item)
		return !IsValid(item.entity)
	end
}
