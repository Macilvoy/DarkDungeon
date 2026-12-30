local characters = require "game.domain.character"
local items = require "game.domain.items"
local skills = require "game.domain.skills"
local quirks = require "game.domain.quirks"
local town = require "game.domain.town"
local hub = require "game.services.hub"
local profiles = require "game.services.profile"
local M = {}

local function available(profile, id)
    for _, entry in ipairs(profile.roster) do
        if entry.id == id then
            assert(entry.status == "available", "adventurer is unavailable or in service")
            return entry
        end
    end
    error("adventurer not found")
end

local function charge(profile, cost)
    assert(profile.gold >= cost, "not enough gold")
    profile.gold = profile.gold - cost
end

local function begin_service(profile, entry, service_id, now, duration)
    entry.status = "resting"
    entry.unavailable_until = now + duration
    entry.service_id = service_id
    if profile.selected_character_id == entry.id then profile.selected_character_id = nil end
    return entry.unavailable_until
end

function M.sanitarium(profile, id, action, injury_id, now)
    local entry = available(profile, id)
    if action == "heal" then
        local missing = entry.stats.max_health - entry.health
        assert(missing > 0, "adventurer is already at full health")
        local cost = hub.care_cost(profile, entry)
        charge(profile, cost)
        entry.health = entry.stats.max_health
        table.insert(entry.history, { type = "sanitarium_heal", health_restored = missing, cost = cost })
        begin_service(profile, entry, "sanitarium", now, town.SERVICE_SECONDS.sanitarium)
        return cost, missing
    elseif action == "treat" then
        local definition = assert(characters.injury_definition(injury_id), "unknown condition")
        assert(not definition.permanent, "permanent limb injuries cannot be treated")
        assert(characters.has_injury(entry, injury_id), "adventurer does not have that condition")
        local cost = hub.care_cost(profile, entry, injury_id)
        charge(profile, cost)
        characters.treat_injury(entry, injury_id)
        begin_service(profile, entry, "sanitarium", now, town.SERVICE_SECONDS.sanitarium)
        return cost, injury_id
    end
    error("unknown Sanitarium action")
end

function M.relieve(profile, id, service_id, remove_quirk, now)
    assert(service_id == "tavern" or service_id == "chapel", "unknown stress service")
    local entry = available(profile, id)
    local quirk = entry.quirk_id and quirks.get(entry.quirk_id) or nil
    if service_id == "chapel" then
        assert(not quirk or quirk.chapel, "this adventurer cannot use the Chapel")
    elseif quirk and quirk.tavern == false then
        error("this adventurer cannot use the Tavern")
    end
    local removed_stress = math.min(entry.stress or 0, 25)
    local removes = remove_quirk and entry.quirk_id == remove_quirk
    if removes and quirk then assert(quirk[service_id] ~= false, "this service cannot relieve that quirk") end
    assert(removed_stress > 0 or removes, "no stress or quirk to relieve")
    local cost = service_id == "chapel" and 10 or 15
    charge(profile, cost)
    entry.stress = (entry.stress or 0) - removed_stress
    if removes then entry.quirk_id = nil end
    table.insert(entry.history, { type = "stress_relieved", service = service_id, amount = removed_stress, removed_quirk = removes and remove_quirk or nil })
    begin_service(profile, entry, service_id, now, town.SERVICE_SECONDS[service_id])
    return cost, removed_stress, removes and remove_quirk or nil
end

function M.blacksmith_upgrade(profile, id, slot, now)
    local entry = available(profile, id)
    assert(slot == "weapon" or slot == "armor" or slot == "accessory", "unknown equipment slot")
    assert(entry.equipment[slot], "equip an item in this slot first")
    entry.gear_upgrades = entry.gear_upgrades or {}
    local level = entry.gear_upgrades[slot] or 0
    assert(level < 3, "equipment is fully upgraded")
    local cost = 40 * (level + 1)
    charge(profile, cost)
    entry.gear_upgrades[slot] = level + 1
    table.insert(entry.history, { type = "gear_upgraded", slot = slot, level = level + 1, cost = cost })
    begin_service(profile, entry, "blacksmith", now, town.SERVICE_SECONDS.blacksmith)
    return cost, level + 1
end

function M.guild_skill(profile, id, skill_id, now)
    local entry = available(profile, id)
    local definition = assert(skills.get(skill_id), "unknown Guild skill")
    entry.skills = entry.skills or {}
    local rank = entry.skills[skill_id] or 0
    assert(rank < definition.max_rank, "skill is fully trained")
    local cost = definition.base_cost * (rank + 1)
    charge(profile, cost)
    entry.skills[skill_id] = rank + 1
    if definition.stat == "max_health" then entry.stats.max_health = entry.stats.max_health + definition.per_rank end
    table.insert(entry.history, { type = "skill_trained", skill_id = skill_id, rank = rank + 1, cost = cost })
    begin_service(profile, entry, "guild", now, town.SERVICE_SECONDS.guild)
    return cost, rank + 1
end

function M.guild_stat(profile, id, stat, now)
    local entry = available(profile, id)
    local cost = hub.train(profile, id, stat)
    begin_service(profile, entry, "guild", now, town.SERVICE_SECONDS.guild)
    return cost
end

function M.begin_hotel_rest(profile, id, now)
    local entry = available(profile, id)
    assert((entry.banked_experience or 0) > 0 or (entry.stress or 0) > 0, "nothing to realize or recover")
    local banked = entry.banked_experience or 0
    entry.banked_experience = 0
    characters.add_experience(entry, banked)
    local stress_removed = entry.stress or 0
    entry.stress = 0
    table.insert(entry.history, { type = "hotel_rest", experience = banked, stress = stress_removed })
    begin_service(profile, entry, "hotel", now, town.SERVICE_SECONDS.hotel)
    return banked, stress_removed, entry.level
end

function M.upgrade_town_hall(profile)
    local level = (profile.facilities.town_hall or 0)
    local cost = town.hall_upgrade_cost(profile.town_rank or "F", level)
    charge(profile, cost)
    profile.facilities.town_hall = level + 1
    return cost, town.capacity(profile.town_rank or "F", level + 1)
end

function M.trade_wagon(profile, action, item_id, amount)
    local item = assert(items.get(item_id), "unknown wagon good")
    assert(item.slot == "trinket" or item.slot == "artifact", "the Nomad Wagon trades trinkets and artifacts")
    if action == "buy" then return hub.buy_item(profile, item_id, amount or 1) end
    assert(action == "sell", "unknown wagon action")
    return hub.sell_item(profile, item_id)
end

function M.status(profile, now)
    local progression_depth = profile.town_progress_depth or profile.deepest_depth or 0
    local rank = town.rank_for_depth(progression_depth)
    return {
        rank = rank.id,
        rank_depth = rank.depth,
        deepest_depth = profile.deepest_depth or 0,
        progression_depth = progression_depth,
        roster_capacity = town.capacity(rank.id, (profile.facilities or {}).town_hall or 0),
        hall_level = (profile.facilities or {}).town_hall or 0,
        next_rank = town.RANKS[(function()
            for i, definition in ipairs(town.RANKS) do if definition.id == rank.id then return i end end
            return #town.RANKS
        end)() + 1],
        now = now,
    }
end

function M.service_recovery(profile, now)
    local changed, recovered = false, {}
    for _, entry in ipairs(profile.roster) do
        if entry.status == "resting" and now >= (entry.unavailable_until or math.huge) then
            entry.status = "available"
            entry.unavailable_until = nil
            local previous = entry.service_id
            entry.service_id = nil
            table.insert(entry.history, { type = "service_completed", service = previous })
            table.insert(recovered, entry.id)
            changed = true
        end
    end
    return changed, recovered
end

function M.apply_expedition_depth(profile, depth, extracted)
    assert(type(depth) == "number" and depth >= 1, "invalid expedition depth")
    local deepest_changed = false
    if depth > (profile.deepest_depth or 0) then
        profile.deepest_depth = depth
        deepest_changed = true
    end
    if extracted ~= false then
        local old_progress = profile.town_progress_depth or 0
        profile.town_progress_depth = old_progress + math.max(1, depth - 1)
    end
    local rank = town.rank_for_depth(profile.town_progress_depth).id
    local rank_changed = rank ~= (profile.town_rank or "F")
    profile.town_rank = rank
    return rank_changed, deepest_changed
end

function M.skills() return skills.definitions end
function M.quirks() return quirks.definitions end
function M.trade_items()
    local result = {}
    for id, item in pairs(items.definitions) do if item.slot == "trinket" or item.slot == "artifact" then result[id] = item end end
    return result
end
M.available = available
return M
