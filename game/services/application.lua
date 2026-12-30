local profiles = require "game.services.profile"
local saves = require "game.services.save_service"
local hub = require "game.services.hub"
local solo = require "game.services.solo_run"
local recruitment = require "game.services.recruitment"
local memorial = require "game.services.memorial"
local M = {}

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end

local function find_character(profile, id)
    for _, entry in ipairs(profile.roster) do if entry.id == id then return entry end end
end

local function hub_available(app)
    assert(not app.profile.active_expedition, "hub operations are unavailable during an expedition")
end

local function restore(app, snapshot)
    app.profile = snapshot
    app.active_run = snapshot.active_expedition
end

local function mutate(app, callback)
    local snapshot = copy(app.profile)
    local ok, first, second, third, fourth = pcall(callback)
    if not ok then
        restore(app, snapshot)
        error(first)
    end
    local saved_ok, saved = pcall(saves.save, app.adapter, app.profile)
    if not saved_ok or saved == false then
        restore(app, snapshot)
        error(saved_ok and "profile save failed" or saved)
    end
    app.active_run = app.profile.active_expedition
    return first, second, third, fourth
end

function M.new(adapter)
    assert(type(adapter) == "table", "save adapter required")
    local profile = saves.load(adapter)
    local active = profile.active_expedition
    if active then
        assert(active.state == "active", "saved expedition is not active")
        local character = find_character(profile, active.character_id)
        assert(character and character.status == "deployed", "saved expedition character is unavailable")
    end
    return { adapter = adapter, profile = profile, active_run = active }
end

function M.save(app)
    return mutate(app, function() return true end)
end

function M.recruitment_candidates(app)
    return mutate(app, function() hub_available(app); return recruitment.get_candidates(app.profile) end)
end

function M.recruit_candidate(app, candidate_id)
    return mutate(app, function() hub_available(app); return recruitment.recruit_candidate(app.profile, candidate_id) end)
end

function M.rename(app, character_id, name)
    return mutate(app, function() hub_available(app); return profiles.rename(app.profile, character_id, name) end)
end

function M.select_character(app, character_id)
    return mutate(app, function() hub_available(app); return hub.select_character(app.profile, character_id) end)
end

function M.equip(app, character_id, item_id)
    return mutate(app, function() hub_available(app); return profiles.equip(app.profile, character_id, item_id) end)
end

local function economy_transaction(app, operation_id, kind, request, callback)
    if operation_id == nil then return callback() end
    assert(type(operation_id) == "string" and operation_id:match("%S"), "economy operation id must be a non-empty string")
    local ledger = app.profile.economy_transactions
    local previous = ledger[operation_id]
    if previous then
        assert(previous.kind == kind, "economy operation id was already used for a different request")
        for key, value in pairs(request) do assert(previous.request[key] == value, "economy operation id was already used for a different request") end
        for key, value in pairs(previous.request) do assert(request[key] == value, "economy operation id was already used for a different request") end
        return previous.result
    end
    local result = callback()
    ledger[operation_id] = { kind = kind, request = copy(request), result = result }
    return result
end

function M.upgrade_facility(app, facility_id, operation_id)
    return mutate(app, function() hub_available(app); return economy_transaction(app, operation_id, "upgrade_facility", { facility_id = facility_id }, function() return hub.upgrade_facility(app.profile, facility_id) end) end)
end

function M.treat_injury(app, character_id, injury_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "treat_injury", { character_id = character_id, injury_id = injury_id }, function()
            return hub.treat_injury(app.profile, character_id, injury_id)
        end)
    end)
end

function M.heal(app, character_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "heal", { character_id = character_id }, function()
            return hub.heal(app.profile, character_id)
        end)
    end)
end

function M.sell_item(app, item_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "sell_item", { item_id = item_id }, function()
            return hub.sell_item(app.profile, item_id)
        end)
    end)
end

function M.train(app, character_id, stat, operation_id)
    return mutate(app, function() hub_available(app); return economy_transaction(app, operation_id, "train", { character_id = character_id, stat = stat }, function() return hub.train(app.profile, character_id, stat) end) end)
end

function M.buy_item(app, item_id, amount, operation_id)
    return mutate(app, function() hub_available(app); return economy_transaction(app, operation_id, "buy_item", { item_id = item_id, amount = amount }, function() return hub.buy_item(app.profile, item_id, amount) end) end)
end

function M.start_expedition(app, dungeon_id)
    return mutate(app, function()
        assert(not app.profile.active_expedition, "an expedition is already active")
        local character_id = assert(app.profile.selected_character_id, "select an adventurer before deployment")
        local session = solo.start(app.profile, character_id, dungeon_id)
        app.profile.active_expedition = session
        return session
    end)
end

local function active_run(app)
    return assert(app.profile.active_expedition, "there is no active expedition")
end

function M.move(app, room_id)
    return mutate(app, function() return solo.move(active_run(app), room_id) end)
end

function M.discover(app)
    return mutate(app, function() return solo.discover(active_run(app)) end)
end

function M.interact(app, interaction_id)
    return mutate(app, function() return solo.interact(active_run(app), interaction_id) end)
end

function M.player_attack(app)
    return mutate(app, function()
        local damage, state, result = solo.player_attack(app.profile, active_run(app))
        if result then app.profile.active_expedition = nil end
        return damage, state, result
    end)
end

function M.use_ability(app)
    return mutate(app, function()
        local amount, state, result = solo.use_ability(app.profile, active_run(app))
        if state == "player_down" then app.profile.active_expedition = nil end
        return amount, state, result
    end)
end

function M.enemy_attack(app)
    return mutate(app, function()
        local damage, state, result, intent = solo.enemy_attack(app.profile, active_run(app))
        if result then app.profile.active_expedition = nil end
        return damage, state, result, intent
    end)
end

function M.defend(app)
    return mutate(app, function()
        local guarded, state, result = solo.defend(app.profile, active_run(app))
        if result then app.profile.active_expedition = nil end
        return guarded, state, result
    end)
end

function M.use_bandage(app)
    return mutate(app, function() return solo.use_bandage(app.profile, active_run(app)) end)
end

function M.use_antidote(app)
    return mutate(app, function() return solo.use_antidote(app.profile, active_run(app)) end)
end

function M.open_door(app, destination_room_id)
    return mutate(app, function() return solo.open_door(app.profile, active_run(app), destination_room_id) end)
end
function M.inspect_hazard(app)
    return solo.inspect_hazard(active_run(app))
end

function M.resolve_hazard(app, action)
    return mutate(app, function()
        local result = solo.resolve_hazard(app.profile, active_run(app), action)
        if result.death_result then app.profile.active_expedition = nil end
        return result
    end)
end

function M.collect_room_loot(app)
    return mutate(app, function() return solo.collect_room_loot(active_run(app)) end)
end

function M.extract(app, operation_id)
    return mutate(app, function()
        local result = solo.extract(app.profile, active_run(app), operation_id)
        app.profile.active_expedition = nil
        return result
    end)
end

function M.retreat(app, operation_id)
    return mutate(app, function()
        local result = solo.retreat(app.profile, active_run(app), operation_id)
        app.profile.active_expedition = nil
        return result
    end)
end

function M.hub_workflow(app)
    return hub.workflow_snapshot(app.profile)
end

function M.memorial_entries(app)
    return memorial.list(app.profile)
end
function M.memorial_record(app, character_id)
    return memorial.find(app.profile, character_id)
end
function M.character_history(app, character_id)
    return memorial.history(app.profile, character_id)
end
function M.current_room(app)
    return solo.current_room(active_run(app))
end

return M
