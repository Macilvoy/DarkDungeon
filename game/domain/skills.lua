local M = {}
M.definitions = {
    weapon_mastery = { name = "Weapon Mastery", stat = "power", per_rank = 1, max_rank = 3, base_cost = 40 },
    guard_drills = { name = "Guard Drills", stat = "defense", per_rank = 1, max_rank = 3, base_cost = 40 },
    endurance = { name = "Endurance", stat = "max_health", per_rank = 2, max_rank = 3, base_cost = 40 },
}
function M.get(id) return M.definitions[id] end
function M.bonus(entry, stat)
    local total = 0
    for id, rank in pairs(entry.skills or {}) do
        local definition = M.get(id)
        if definition and definition.stat == stat then total = total + rank * definition.per_rank end
    end
    return total
end
return M
