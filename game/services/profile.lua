local character = require "game.domain.character"
local items = require "game.domain.items"
local classes = require "game.domain.classes"
local traits = require "game.domain.traits"
local quirks = require "game.domain.quirks"
local town = require "game.domain.town"
local skills = require "game.domain.skills"
local M = {}
local SAVE_VERSION = 21
local function copy_value(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy_value(key)] = copy_value(item) end
    return result
end
local function find_character(profile, id)
    for _, entry in ipairs(profile.roster) do if entry.id == id then return entry end end
end
function M.new()
    return { version = SAVE_VERSION, next_character_id = 1, next_expedition_id = 1, roster = {}, memorial = {},
        inventory = { bandage = 2, rusty_sword = 1, leather_armor = 1, food_ration = 2 }, gold = 100, expedition_results = {},
        recruitment_cycle = 0, recruitment_candidates = {}, economy_transactions = {}, facilities = { training_hall = 0 },
        deepest_depth = 0, town_progress_depth = 0, town_rank = "F", party_binding = nil, expedition_choice_cycle = 0 }
end
function M.roster_count(profile)
    local count = 0
    for _, entry in ipairs(profile.roster) do if entry.status ~= "dead" then count = count + 1 end end
    return count
end
function M.recruit(profile, name, class_id, trait_id, quirk_id)
    local town = require "game.domain.town"
    local capacity = town.capacity(profile.town_rank or "F", (profile.facilities or {}).town_hall or 0)
    assert(M.roster_count(profile) < capacity, "roster is full")
    local id = "adventurer-" .. tostring(profile.next_character_id)
    local entry = character.create(id, name, class_id, trait_id, quirk_id)
    profile.next_character_id = profile.next_character_id + 1
    table.insert(entry.history, { type = "recruited", class_id = class_id, trait_id = entry.trait_id })
    table.insert(profile.roster, entry)
    return entry
end
function M.rename(profile, id, name)
    local entry = assert(find_character(profile, id), "character not found")
    assert(type(name) == "string" and name:match("%S"), "name is required")
    local previous = entry.name
    entry.name = name
    entry.history = entry.history or {}
    table.insert(entry.history, { type = "renamed", previous_name = previous, name = name })
    return entry
end
function M.equip(profile, id, item_id)
    local entry = assert(find_character(profile, id), "character not found")
    assert(character.is_deployable(entry), "character is not available")
    local definition = assert(items.get(item_id), "unknown item")
    assert(definition.slot == "weapon" or definition.slot == "armor" or definition.slot == "accessory", "item cannot be equipped")
    local count = profile.inventory[item_id] or 0
    assert(count > 0, "item not owned")
    local previous = entry.equipment[definition.slot]
    profile.inventory[item_id] = count - 1
    if previous then profile.inventory[previous] = (profile.inventory[previous] or 0) + 1 end
    entry.equipment[definition.slot] = item_id
    entry.history = entry.history or {}
    table.insert(entry.history, { type = "equipped", item_id = item_id, slot = definition.slot })
    return entry
end
function M.deploy(profile, id, metadata)
    local entry = assert(find_character(profile, id), "character not found")
    assert(character.is_deployable(entry), "character is not available")
    entry.status = "deployed"
    entry.history = entry.history or {}
    metadata = metadata or {}
    table.insert(entry.history, { type = "deployed", expedition_id = metadata.expedition_id, dungeon_id = metadata.dungeon_id })
    return entry
end
function M.return_from_expedition(profile, id, outcome, metadata)
    local entry = assert(find_character(profile, id), "character not found")
    assert(entry.status == "deployed", "character is not deployed")
    assert(outcome == "extracted" or outcome == "retreated" or outcome == "dead", "invalid outcome")
    metadata = metadata or {}
    entry.history = entry.history or {}
    table.insert(entry.history, {
        type = outcome, expedition_id = metadata.expedition_id, dungeon_id = metadata.dungeon_id,
        cause = metadata.cause, objectives = copy_value(metadata.objectives), gold_reward = metadata.gold_reward or 0,
        room_id = metadata.room_id, enemy_id = metadata.enemy_id,
    })
    if outcome == "dead" then
        entry.status = "dead"
        if profile.selected_character_id == entry.id then profile.selected_character_id = nil end
        table.insert(profile.memorial, {
            id = entry.id, name = entry.name, class_id = entry.class_id, level = entry.level,
            cause = metadata.cause or "Unknown", dungeon_id = metadata.dungeon_id,
            expedition_id = metadata.expedition_id, room_id = metadata.room_id, enemy_id = metadata.enemy_id,
            trait_id = entry.trait_id, final_stats = copy_value(entry.stats), final_health = entry.health,
            equipment = copy_value(entry.equipment), injuries = copy_value(entry.injuries),
            history = copy_value(entry.history),
        })
    else
        entry.status = "available"
        character.add_experience_to_bank(entry, metadata.experience_awarded or 0)
        if entry.health > 0 and entry.health <= math.floor(entry.stats.max_health * 0.25) then
            character.add_injury(entry, "wounded")
        end
    end
    return entry
end
function M.add_item(profile, item_id, amount)
    assert(items.get(item_id), "unknown item")
    assert(type(amount) == "number" and amount > 0 and amount == math.floor(amount), "amount must be a positive integer")
    profile.inventory[item_id] = (profile.inventory[item_id] or 0) + amount
end
function M.validate(profile)
    assert(type(profile) == "table", "profile must be a table")
    assert(profile.version == SAVE_VERSION, "unsupported save version")
    assert(type(profile.roster) == "table" and type(profile.memorial) == "table", "invalid profile collections")
    assert(type(profile.inventory) == "table" and type(profile.expedition_results) == "table", "invalid profile state")
    assert(type(profile.gold) == "number" and profile.gold >= 0, "invalid gold balance")
    assert(type(profile.recruitment_cycle) == "number" and profile.recruitment_cycle >= 0 and profile.recruitment_cycle == math.floor(profile.recruitment_cycle), "invalid recruitment cycle")
    assert(type(profile.recruitment_candidates) == "table", "invalid recruitment candidates")
    assert(type(profile.economy_transactions) == "table", "invalid economy transaction ledger")
    assert(type(profile.facilities) == "table", "invalid facility state")
    assert(type(profile.facilities.training_hall) == "number" and profile.facilities.training_hall >= 0 and profile.facilities.training_hall <= 2 and profile.facilities.training_hall == math.floor(profile.facilities.training_hall), "invalid training hall level")
    local hall = profile.facilities.town_hall or 0
    assert(type(hall) == "number" and hall >= 0 and hall <= town.HALL_MAX_LEVEL and hall == math.floor(hall), "invalid Town Hall level")
    assert(type(profile.deepest_depth) == "number" and profile.deepest_depth >= 0 and profile.deepest_depth == math.floor(profile.deepest_depth), "invalid deepest depth")
    assert(type(profile.town_progress_depth) == "number" and profile.town_progress_depth >= 0 and profile.town_progress_depth == math.floor(profile.town_progress_depth), "invalid town progression depth")
    assert(profile.town_rank == town.rank_for_depth(profile.town_progress_depth).id, "town rank does not match progression depth")
    assert(type(profile.expedition_choice_cycle or 0) == "number" and (profile.expedition_choice_cycle or 0) >= 0, "invalid expedition choice cycle")
    if profile.party_binding then
        assert(not profile.active_expedition, "a party binding and solo expedition cannot coexist")
        local binding = profile.party_binding
        assert(type(binding.party_id) == "string" and type(binding.player_id) == "string" and type(binding.character_id) == "string", "invalid party character binding")
        assert(find_character(profile, binding.character_id), "party binding character is missing")
        assert(type(binding.committed) == "boolean", "party binding state is missing")
    end
    for operation_id, transaction in pairs(profile.economy_transactions) do
        assert(type(operation_id) == "string" and operation_id:match("%S"), "invalid economy operation id")
        assert(type(transaction) == "table" and type(transaction.kind) == "string" and type(transaction.request) == "table", "invalid economy transaction")
        assert(type(transaction.result) == "number" and transaction.result >= 0, "invalid economy transaction result")
    end
    local candidate_ids = {}
    for _, candidate in ipairs(profile.recruitment_candidates) do
        assert(type(candidate.id) == "string" and not candidate_ids[candidate.id], "duplicate or invalid candidate id")
        candidate_ids[candidate.id] = true
        assert(type(candidate.name) == "string" and candidate.name:match("%S"), "invalid candidate name")
        assert(traits.get(candidate.trait_id), "invalid candidate trait")
        assert(classes.get(candidate.class_id), "invalid candidate class")
    end
    if profile.next_expedition_id ~= nil then
        assert(type(profile.next_expedition_id) == "number" and profile.next_expedition_id >= 1 and profile.next_expedition_id == math.floor(profile.next_expedition_id), "invalid next expedition id")
    end
    local ids = {}
    for _, entry in ipairs(profile.roster) do
        assert(type(entry.id) == "string" and not ids[entry.id], "duplicate or invalid character id")
        ids[entry.id] = true
        assert(entry.status == "available" or entry.status == "resting" or entry.status == "deployed" or entry.status == "dead", "invalid character status")
        assert(type(entry.history) == "table", "character history is missing")
        assert(traits.get(entry.trait_id), "invalid character trait")
        assert(type(entry.injuries) == "table", "character injuries are missing")
        assert(type(entry.health) == "number" and entry.health >= 0 and entry.health <= entry.stats.max_health, "invalid character health")
        assert(type(entry.banked_experience) == "number" and entry.banked_experience >= 0 and entry.banked_experience == math.floor(entry.banked_experience), "invalid banked experience")
        assert(type(entry.stress) == "number" and entry.stress >= 0 and entry.stress <= 100, "invalid character stress")
        assert(entry.quirk_id == nil or quirks.get(entry.quirk_id), "invalid character quirk")
        assert(type(entry.skills) == "table" and type(entry.gear_upgrades) == "table", "missing character progression data")
        for skill_id, rank in pairs(entry.skills) do
            local definition = assert(skills.get(skill_id), "unknown character skill")
            assert(type(rank) == "number" and rank >= 0 and rank <= definition.max_rank and rank == math.floor(rank), "invalid character skill rank")
        end
        for slot, rank in pairs(entry.gear_upgrades) do
            assert((slot == "weapon" or slot == "armor" or slot == "accessory") and type(rank) == "number" and rank >= 0 and rank <= 3 and rank == math.floor(rank), "invalid equipment upgrade")
        end
        if entry.status == "resting" then assert(type(entry.unavailable_until) == "number", "resting character needs a recovery time") end
        for _, injury_id in ipairs(entry.injuries) do assert(character.injury_definition(injury_id), "unknown character injury") end
    end
    for _, record in ipairs(profile.memorial) do
        assert(type(record.id) == "string" and type(record.name) == "string", "invalid memorial record")
        assert(type(record.cause) == "string" and type(record.history) == "table", "memorial history is missing")
        assert(traits.get(record.trait_id), "memorial trait is missing or invalid")
        assert(type(record.final_stats) == "table" and type(record.equipment) == "table" and type(record.injuries) == "table", "memorial final-state snapshot is missing")
        if record.final_health ~= nil then assert(type(record.final_health) == "number" and record.final_health >= 0, "invalid memorial final health") end
    end
    if profile.active_expedition then
        local run = profile.active_expedition
        assert(type(run) == "table" and run.state == "active" and type(run.character_id) == "string", "invalid active expedition")
        assert(type(run.objectives) == "table", "active expedition objectives are missing")
        assert(type(run.visited) == "table" and type(run.discovered) == "table", "active expedition room state is missing")
        assert(type(run.collected_rooms) == "table" and type(run.loot) == "table", "active expedition loot state is missing")
        assert(type(run.interactions) == "table", "active expedition interaction state is missing")
        for interaction_id, used in pairs(run.interactions) do
            assert(type(interaction_id) == "string" and used == true, "invalid active expedition interaction state")
        end
        assert(type(run.unlocked_doors) == "table", "active expedition door state is missing")
        assert(type(run.hazards) == "table", "active expedition hazard state is missing")
        assert(type(run.defeated_enemies) == "table", "active expedition defeated-enemy state is missing")
        assert(type(run.pending_statuses) == "table", "active expedition pending status state is missing")
        for status_id, effect in pairs(run.pending_statuses) do assert(type(status_id) == "string" and type(effect) == "table" and type(effect.turns) == "number", "invalid pending expedition status") end
        for room_id, defeated in pairs(run.defeated_enemies) do assert(type(room_id) == "string" and defeated == true, "invalid defeated-enemy state") end
        for room_id, state in pairs(run.hazards) do
            assert(type(room_id) == "string" and (state == "disarmed" or state == "triggered"), "invalid active expedition hazard state")
        end
        local deployed = find_character(profile, run.character_id)
        assert(deployed and deployed.status == "deployed", "active expedition character must be deployed")
    end
    return true
end
M.SAVE_VERSION = SAVE_VERSION
return M
