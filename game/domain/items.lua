local M = {}
M.definitions = {
    rusty_sword = { name = "Rusty Sword", slot = "weapon", power = 2, cost = 20 },
    iron_sword = { name = "Iron Sword", slot = "weapon", power = 4, cost = 60 },
    leather_armor = { name = "Leather Armor", slot = "armor", defense = 1, cost = 30 },
    bandage = { name = "Bandage", slot = "consumable", healing = 8, stackable = true, cost = 10 },
    antidote = { name = "Antidote", slot = "consumable", cures = { "poison" }, stackable = true, cost = 15 },
    crypt_key = { name = "Crypt Key", slot = "quest", stackable = false },
    disarm_kit = { name = "Disarm Kit", slot = "tool", stackable = true, cost = 20 },
    food_ration = { name = "Food Ration", slot = "supply", stackable = true, cost = 6 },
    torch = { name = "Torch", slot = "supply", stackable = true, cost = 12 },
    rope = { name = "Climbing Rope", slot = "tool", stackable = true, cost = 15 },
    copper_charm = { name = "Copper Charm", slot = "trinket", stackable = false, cost = 30 },
    sealed_idol = { name = "Sealed Idol", slot = "artifact", stackable = false, cost = 80 },
}
function M.get(item_id) return M.definitions[item_id] end
return M
