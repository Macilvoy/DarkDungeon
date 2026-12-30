local M = {}

-- Founder-town progression is intentionally provisional.
M.RANKS = {
    { id = "F", depth = 0, quota = 8 },
    { id = "E", depth = 2, quota = 10 },
    { id = "D", depth = 4, quota = 12 },
    { id = "C", depth = 6, quota = 14 },
    { id = "B", depth = 8, quota = 16 },
    { id = "A", depth = 10, quota = 18 },
    { id = "S", depth = 12, quota = 20 },
}
M.HALL_BASE_CAPACITY = 8
M.HALL_CAPACITY_PER_LEVEL = 2
M.HALL_MAX_LEVEL = 6
M.HALL_UPGRADE_COSTS = { 100, 200, 350, 550, 800, 1100 }
M.SERVICE_SECONDS = { sanitarium = 60, tavern = 45, chapel = 45, hotel = 30, guild = 25, blacksmith = 20 }

function M.rank_for_depth(depth)
    local result = M.RANKS[1]
    for _, rank in ipairs(M.RANKS) do
        if depth >= rank.depth then result = rank else break end
    end
    return result
end

function M.rank_index(rank_id)
    for index, rank in ipairs(M.RANKS) do if rank.id == rank_id then return index end end
    return 1
end

function M.challenge(rank_id)
    local steps = M.rank_index(rank_id) - 1
    return { health = steps * 2, power = math.floor(steps / 2), defense = math.floor(steps / 3) }
end

-- Each rank adds a deterministic rare-drop opportunity. Results are stable across
-- reloads and repeated loot inspection because the room can only be collected once.
function M.rare_loot(rank_id, expedition_number, depth)
    local steps = M.rank_index(rank_id) - 1
    local roll = ((expedition_number * 7 + depth * 3) % 6) + 1
    if steps >= 6 and roll <= steps - 4 then return "sealed_idol" end
    if steps >= 3 and roll <= steps - 1 then return "copper_charm" end
    return nil
end

function M.capacity(rank_id, hall_level)
    local rank
    for _, definition in ipairs(M.RANKS) do if definition.id == rank_id then rank = definition end end
    rank = assert(rank, "unknown town rank")
    return math.min(rank.quota, M.HALL_BASE_CAPACITY + hall_level * M.HALL_CAPACITY_PER_LEVEL)
end

function M.hall_upgrade_cost(rank_id, hall_level)
    assert(M.capacity(rank_id, hall_level) < M.capacity(rank_id, hall_level + 1), "Town Hall capacity is at its current rank limit")
    return assert(M.HALL_UPGRADE_COSTS[hall_level + 1], "Town Hall is at maximum level")
end

return M
