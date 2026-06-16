ITEM.base = "base_clothing"
ITEM.name = "Suit"
ITEM.description = "A whole-body uniform."
ITEM.category = "Clothing"
ITEM.width = 1
ITEM.height = 1
ITEM.weight = 1.0
ITEM.slot = "torso" -- Suits always go to the Torso slot

-- List of slots restricted by this suit (default to restricting all)
ITEM.restrictedSlots = {
    head = true,
    face = true,
    hands = true,
    legs = true,
    feet = true
}
