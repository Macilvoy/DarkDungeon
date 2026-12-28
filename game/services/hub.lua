local profiles = require "game.services.profile"
local items = require "game.domain.items"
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
function M.workflow_snapshot(profile)
    local active = profile.active_expedition
    local living = profiles.roster_count(profile)
    local selected
    if profile.selected_character_id then
        for _, entry in ipairs(profile.roster) do
            if entry.id == profile.selected_character_id and entry.status == "available" then
                selected = entry
                break
            end
        end
    end
    local state
    if active then state = "expedition"
    elseif living == 0 then state = "recruitment"
    elseif selected then state = "prepared"
    else state = "roster" end
    return {
        state = state,
        selected_character_id = selected and selected.id or nil,
        active_expedition_id = active and active.id or nil,
        can_recruit = not active and living < 8,
        can_manage_roster = not active and living > 0,
        can_select_character = not active and living > 0,
        can_start_expedition = not active and selected ~= nil,
        can_view_memorial = true,
    }
end
function M.buy_item(profile, item_id, amount)
    local definition = assert(items.get(item_id), "unknown item")
    assert(type(amount) == "number" and amount > 0 and amount == math.floor(amount), "amount must be a positive integer")
    assert(type(definition.cost) == "number" and definition.cost > 0, "item is not purchasable")
    local cost = amount * definition.cost
    assert(profile.gold >= cost, "not enough gold")
    profiles.add_item(profile, item_id, amount)
    profile.gold = profile.gold - cost
    return cost
end
return M
