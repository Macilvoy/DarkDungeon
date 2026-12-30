local profiles = require "game.services.profile"
local items = require "game.domain.items"
local characters = require "game.domain.character"
local town = require "game.domain.town"
local M = {}
local FACILITIES = {
    training_hall = { max_level = 2, upgrade_costs = { 50, 100 }, discount = { 0, 0.10, 0.20 } },
    blacksmith = { max_level = 2, upgrade_costs = { 50, 100 }, discount = { 0, 0.05, 0.10 } },
    infirmary = { max_level = 2, upgrade_costs = { 50, 100 }, discount = { 0, 0.10, 0.20 } },
    recruitment_hall = { max_level = 2, upgrade_costs = { 50, 100 }, discount = { 0, 0.10, 0.20 } },
}
local function facility_level(profile, facility_id)
    return (profile.facilities and profile.facilities[facility_id]) or 0
end
function M.facility_discount(profile, facility_id)
    local definition = assert(FACILITIES[facility_id], "unknown facility")
    return definition.discount[facility_level(profile, facility_id) + 1] or 0
end
function M.recruitment_discount(profile) return M.facility_discount(profile, "recruitment_hall") end
function M.select_character(profile, character_id)
    local found
    for _, entry in ipairs(profile.roster) do
        if entry.id == character_id and entry.status == "available" then found = entry end
    end
    assert(found, "available character not found")
    profile.selected_character_id = character_id
    return found
end
function M.training_cost(profile, entry)
    return math.max(1, math.floor(25 * entry.level * (1 - M.facility_discount(profile, "training_hall"))))
end

function M.care_cost(profile, entry, injury_id)
    local base = entry.stats.max_health - entry.health
    if injury_id then base = assert(characters.injury_definition(injury_id), "unknown injury").recovery_cost end
    if base <= 0 then return 0 end
    return math.max(1, math.floor(base * (1 - M.facility_discount(profile, "infirmary"))))
end

function M.heal(profile, character_id)
    local entry
    for _, candidate in ipairs(profile.roster) do
        if candidate.id == character_id then entry = candidate; break end
    end
    assert(entry and entry.status == "available", "available character not found")
    local cost = M.care_cost(profile, entry)
    assert(cost > 0, "already at full health")
    assert(profile.gold >= cost, "not enough gold")
    profile.gold = profile.gold - cost
    entry.health = entry.stats.max_health
    return cost
end

function M.sale_price(item_id)
    local item = items.get(item_id)
    if item and item.cost and item.slot ~= "quest" then return math.floor(item.cost / 2) end
end

function M.sell_item(profile, item_id)
    local price = assert(M.sale_price(item_id), "item cannot be sold")
    local count = profile.inventory[item_id] or 0
    assert(count >= 1, "item not in storage")
    profile.inventory[item_id] = count - 1
    profile.gold = profile.gold + price
    return price
end

function M.train(profile, character_id, stat)
    local entry
    for _, candidate in ipairs(profile.roster) do if candidate.id == character_id then entry = candidate end end
    assert(entry and entry.status == "available", "available character not found")
    assert(stat == "power" or stat == "defense" or stat == "max_health", "unsupported training stat")
    local cost = M.training_cost(profile, entry)
    assert(profile.gold >= cost, "not enough gold")
    profile.gold = profile.gold - cost
    entry.stats[stat] = entry.stats[stat] + 1
    if stat == "max_health" then entry.health = entry.health + 1 end
    return cost
end
function M.treat_injury(profile, character_id, injury_id)
    local entry
    for _, candidate in ipairs(profile.roster) do if candidate.id == character_id then entry = candidate; break end end
    assert(entry and entry.status == "available", "available character not found")
    local definition = assert(characters.injury_definition(injury_id), "unknown injury")
    assert(characters.has_injury(entry, injury_id), "character does not have this injury")
    local cost = M.care_cost(profile, entry, injury_id)
    assert(profile.gold >= cost, "not enough gold")
    characters.treat_injury(entry, injury_id)
    profile.gold = profile.gold - cost
    return cost
end
function M.upgrade_facility(profile, facility_id)
    local definition = assert(FACILITIES[facility_id], "unknown facility")
    profile.facilities = profile.facilities or {}
    local level = profile.facilities[facility_id] or 0
    assert(level < definition.max_level, "facility is already at maximum level")
    local cost = assert(definition.upgrade_costs[level + 1], "facility upgrade cost is missing")
    assert(profile.gold >= cost, "not enough gold")
    profile.gold = profile.gold - cost
    profile.facilities[facility_id] = level + 1
    return cost, level + 1
end
function M.facility_upgrade_cost(profile, facility_id)
    local definition = assert(FACILITIES[facility_id], "unknown facility")
    local level = facility_level(profile, facility_id)
    return definition.upgrade_costs[level + 1], level, definition.max_level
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
    local injured = 0
    for _, entry in ipairs(profile.roster) do if entry.status == "available" and #(entry.injuries or {}) > 0 then injured = injured + 1 end end
    local rank = town.rank_for_depth(profile.town_progress_depth or profile.deepest_depth or 0)
    local roster_capacity = town.capacity(rank.id, (profile.facilities or {}).town_hall or 0)
    local state
    if active then state = "expedition"
    elseif profile.party_binding then state = "party"
    elseif living == 0 then state = "recruitment"
    elseif selected then state = "prepared"
    else state = "roster" end
    return {
        state = state,
        selected_character_id = selected and selected.id or nil,
        active_expedition_id = active and active.id or nil,
        can_recruit = not active and not profile.party_binding and living < roster_capacity,
        can_manage_roster = not active and not profile.party_binding and living > 0,
        can_select_character = not active and not profile.party_binding and living > 0,
        can_start_expedition = not active and not profile.party_binding and selected ~= nil,
        can_view_memorial = true,
        injured_characters = injured,
        can_treat_injuries = not active and injured > 0,
        facility_levels = profile.facilities,
        town_rank = rank.id, deepest_depth = profile.deepest_depth or 0,
        town_progress_depth = profile.town_progress_depth or profile.deepest_depth or 0,
        roster_capacity = roster_capacity,
        party_binding = profile.party_binding,
    }
end
function M.purchase_price(profile, item_id)
    local definition = assert(items.get(item_id), "unknown item")
    assert(type(definition.cost) == "number" and definition.cost > 0, "item is not purchasable")
    return math.max(1, math.floor(definition.cost * (1 - M.facility_discount(profile, "blacksmith"))))
end
function M.buy_item(profile, item_id, amount)
    assert(type(amount) == "number" and amount > 0 and amount == math.floor(amount), "amount must be a positive integer")
    local unit_cost = M.purchase_price(profile, item_id)
    local cost = amount * unit_cost
    assert(profile.gold >= cost, "not enough gold")
    profiles.add_item(profile, item_id, amount)
    profile.gold = profile.gold - cost
    return cost
end
return M
