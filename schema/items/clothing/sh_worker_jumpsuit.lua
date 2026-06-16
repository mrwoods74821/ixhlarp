ITEM.base = "base_suit"
ITEM.name = "Worker Jumpsuit"
ITEM.description = "A rugged work jumpsuit designed for manual labor."
ITEM.model = "models/resonance/items/citizen_suit_hla.mdl"
ITEM.bodyGroups = {torso = 45, legs = 15, suit = 1}
ITEM.weight = 1.2

-- Restricted slots (cannot wear pants/legs while wearing a jumpsuit)
ITEM.restrictedSlots = {
    legs = true
}
