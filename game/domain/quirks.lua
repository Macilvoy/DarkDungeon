local M = {}
M.definitions = {
    stalwart = { name = "Stalwart", chapel = true, tavern = false },
    devout = { name = "Devout", chapel = true, tavern = false },
    faithless = { name = "Faithless", chapel = false, tavern = true },
    homesick = { name = "Homesick", chapel = true, tavern = true },
    restless = { name = "Restless", chapel = true, tavern = true },
}
local pools = {
    knight = { "stalwart", "restless", "homesick" },
    rogue = { "faithless", "restless", "homesick" },
    cleric = { "devout", "homesick", "restless" },
}
function M.get(id) return M.definitions[id] end
function M.for_recruitment(class_id, cycle)
    local pool = assert(pools[class_id], "quirk pool missing for class")
    return pool[(cycle - 1) % #pool + 1]
end
return M
