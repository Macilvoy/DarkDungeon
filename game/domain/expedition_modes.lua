local M = {}

-- Prototype destination and finish variants. Rotation is deterministic per profile.
M.options = {
    { id = "catacombs_normal", dungeon_id = "catacombs", finish_type = "normal", label = "Catacombs · Find the exit" },
    { id = "catacombs_task", dungeon_id = "catacombs", finish_type = "task", task_id = "seal_reliquary", label = "Catacombs · Seal the reliquary" },
    { id = "drowned_chapel_boss", dungeon_id = "drowned_chapel", finish_type = "boss", boss_id = "drowned_prior", label = "Drowned Chapel · Defeat the Prior" },
}

function M.list(cycle)
    cycle = math.max(0, math.floor(tonumber(cycle) or 0))
    local n = #M.options
    local offset = cycle % n
    local count = cycle % 4 == 3 and 2 or n
    local result = {}
    for i = 1, count do
        result[i] = M.options[((offset + i - 1) % n) + 1]
    end
    return result
end

function M.find(id, cycle)
    for _, option in ipairs(M.list(cycle)) do if option.id == id then return option end end
    return nil
end

return M
