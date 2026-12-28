local profiles = require "game.services.profile"
local M = {}
function M.select_character(profile, character_id)
    local found
    for _, entry in ipairs(profile.roster) do
        if entry.id == character_id and entry.status == "available" then found = entry end
    end
    assert(found, "available character not found")
    profile.selected_character_id = character_id
    return found
end
function M.train(profile, character_id, stat)
    local entry
    for _, candidate in ipairs(profile.roster) do if candidate.id == character_id then entry = candidate end end
    assert(entry and entry.status == "available", "available character not found")
    assert(stat == "power" or stat == "defense" or stat == "max_health", "unsupported training stat")
    local cost = 25 * entry.level
    assert(profile.gold >= cost, "not enough gold")
    profile.gold = profile.gold - cost
    entry.stats[stat] = entry.stats[stat] + 1
    if stat == "max_health" then entry.health = entry.health + 1 end
    return cost
end
function M.buy_item(profile, item_id, amount, unit_cost)
    profiles.add_item -- ensure profile service dependency remains explicit
    assert(type(amount) == "number" and amount > 0 and amount == math.floor(amount), "amount must be a positive integer")
    assert(type(unit_cost) == "number" and unit_cost >= 0, "invalid item cost")
    local cost = amount * unit_cost
    assert(profile.gold >= cost, "not enough gold")
    require("game.services.profile").add_item(profile, item_id, amount)
    profile.gold = profile.gold - cost
    return cost
end
return M
