local M = {}
M.definitions = {
    knight = { name = "Knight", stats = { max_health = 32, power = 7, defense = 4, speed = 4 } },
    rogue = { name = "Rogue", stats = { max_health = 22, power = 8, defense = 2, speed = 8 } },
    cleric = { name = "Cleric", stats = { max_health = 26, power = 5, defense = 3, speed = 5 } },
}
function M.get(class_id) return M.definitions[class_id] end
function M.list() return { "knight", "rogue", "cleric" } end
return M
