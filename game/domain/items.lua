local M = {}
M.definitions = {
    rusty_sword = { name = "Rusty Sword", slot = "weapon", power = 2 },
    iron_sword = { name = "Iron Sword", slot = "weapon", power = 4 },
    leather_armor = { name = "Leather Armor", slot = "armor", defense = 1 },
    bandage = { name = "Bandage", slot = "consumable", healing = 8, stackable = true },
}
function M.get(item_id) return M.definitions[item_id] end
return M
