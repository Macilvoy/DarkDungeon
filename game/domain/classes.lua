local M = {}
M.definitions = {
    knight = { name = "Knight", stats = { max_health = 32, power = 7, defense = 4, speed = 4 },
        ability = { id = "shield_bash", name = "Shield Bash", description = "Strike hard and guard against the next enemy attack.", effect = "guarded_strike", bonus_damage = 2 } },
    rogue = { name = "Rogue", stats = { max_health = 22, power = 8, defense = 2, speed = 8 },
        ability = { id = "precision_strike", name = "Precision Strike", description = "Deal bonus damage that ignores an enemy's Brace.", effect = "piercing_strike", bonus_damage = 4 } },
    cleric = { name = "Cleric", stats = { max_health = 26, power = 5, defense = 3, speed = 5 },
        ability = { id = "restorative_prayer", name = "Restorative Prayer", description = "Restore health, cleanse Bleeding, or ward against the next attack.", effect = "mend", healing = 8, cleanses = { "bleeding", "weakened" }, ward_if_full = true } },
}
function M.get(class_id) return M.definitions[class_id] end
function M.get_ability(class_id)
    local definition = M.get(class_id)
    return definition and definition.ability or nil
end
function M.list() return { "knight", "rogue", "cleric" } end
return M
