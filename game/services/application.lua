local profiles = require "game.services.profile"
local saves = require "game.services.save_service"
local hub = require "game.services.hub"
local solo = require "game.services.solo_run"
local recruitment = require "game.services.recruitment"
local memorial = require "game.services.memorial"
local town_services = require "game.services.town"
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
    assert(not app.profile.party_binding, "company management is locked while a party session is active")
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

local function economy_transaction(app, operation_id, kind, request, callback)
    if operation_id == nil then return callback() end
    assert(type(operation_id) == "string" and operation_id:match("%S"), "economy operation id must be a non-empty string")
    local ledger = app.profile.economy_transactions
    local previous = ledger[operation_id]
    if previous then
        assert(previous.kind == kind, "economy operation id was already used for a different request")
        for key, value in pairs(request) do assert(previous.request[key] == value, "economy operation id was already used for a different request") end
        for key in pairs(previous.request) do assert(request[key] ~= nil, "economy operation id was already used for a different request") end
        return previous.result
    end
    local result = callback()
    ledger[operation_id] = { kind = kind, request = copy(request), result = result }
    return result
end

function M.new(adapter, options)
    assert(type(adapter) == "table", "save adapter required")
    options = options or {}
    local clock = options.clock or os.time
    assert(type(clock) == "function", "clock must be a function")
    local profile = saves.load(adapter)
    local active = profile.active_expedition
    if active then
        assert(active.state == "active", "saved expedition is not active")
        local character = find_character(profile, active.character_id)
        assert(character and character.status == "deployed", "saved expedition character is unavailable")
    end
    return { adapter = adapter, profile = profile, active_run = active, clock = clock }
end

function M.bind_party_character(app, party_id, player_id, character_id)
    return mutate(app, function()
        assert(not app.profile.active_expedition, "cannot bind a party character during a solo expedition")
        assert(type(party_id) == "string" and party_id:match("%S"), "party id required")
        assert(type(player_id) == "string" and player_id:match("%S"), "player id required")
        local entry = find_character(app.profile, character_id)
        assert(entry and entry.status == "available", "party character is unavailable")
        local previous = app.profile.party_binding
        if previous then
            assert(previous.party_id == party_id and previous.player_id == player_id and previous.character_id == character_id,
                "another party session is already bound")
            return previous
        end
        app.profile.selected_character_id = character_id
        app.profile.party_binding = { party_id = party_id, player_id = player_id, character_id = character_id, committed = false }
        return app.profile.party_binding
    end)
end

function M.release_party_binding(app, party_id, player_id)
    return mutate(app, function()
        local binding = assert(app.profile.party_binding, "there is no active party binding")
        assert(binding.party_id == party_id and binding.player_id == player_id, "party binding identity does not match")
        app.profile.party_binding = nil
        return true
    end)
end

function M.recover_party_binding(app, party_id, player_id, authoritative_reason)
    local allowed = authoritative_reason == "party_not_found" or authoritative_reason == "party_disbanded" or authoritative_reason == "party_closed"
    assert(allowed, "party binding recovery requires an authoritative missing or closed session")
    return M.release_party_binding(app, party_id, player_id)
end

local function equal_values(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for key, value in pairs(a) do if not equal_values(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end

function M.commit_party_result(app, record)
    return mutate(app, function()
        assert(type(record) == "table", "party result must be a table")
        local operation_id = assert(record.operation_id, "party result operation id required")
        assert(type(operation_id) == "string" and operation_id:match("%S"), "party result operation id required")
        local prior = app.profile.expedition_results[operation_id]
        if prior then
            assert(prior.source == "party" and equal_values(prior.source_record, record), "party result operation id was reused")
            return copy(prior)
        end
        local binding = assert(app.profile.party_binding, "party result has no matching bound session")
        assert(record.party_id == binding.party_id and record.player_id == binding.player_id,
            "party result session identity does not match")
        assert(record.character_id == binding.character_id, "party result character does not match the bound adventurer")
        assert(record.outcome == "extracted" or record.outcome == "retreated" or record.outcome == "dead", "invalid party outcome")
        assert(type(record.dungeon_id) == "string" and require("game.domain.dungeons").get(record.dungeon_id), "unknown party dungeon")
        assert(type(record.depth) == "number" and record.depth >= 1 and record.depth == math.floor(record.depth), "invalid party depth")
        local gold = record.gold_reward or 0
        assert(type(gold) == "number" and gold >= 0 and gold == math.floor(gold), "invalid party gold reward")
        local xp = record.experience_awarded or 0
        assert(type(xp) == "number" and xp >= 0 and xp == math.floor(xp), "invalid party experience reward")
        local stress = record.stress or 0
        assert(type(stress) == "number" and stress >= 0 and stress == math.floor(stress), "invalid party stress")
        local loot = record.loot or {}
        assert(type(loot) == "table", "invalid party loot")
        for item_id, count in pairs(loot) do
            assert(require("game.domain.items").get(item_id), "unknown party loot item")
            assert(type(count) == "number" and count > 0 and count == math.floor(count), "invalid party loot count")
        end
        local hero = assert(find_character(app.profile, binding.character_id), "bound adventurer is missing")
        assert(hero.status == "available", "bound adventurer is unavailable")
        assert(type(record.max_health) == "number" and record.max_health == hero.stats.max_health,
            "party result max health does not match the bound adventurer")
        assert(type(record.health) == "number" and record.health >= 0 and record.health <= record.max_health
            and record.health == math.floor(record.health), "invalid party result health")
        assert((record.outcome == "dead") == (record.health == 0), "party result health does not match outcome")
        local run_id = "party-" .. operation_id
        profiles.deploy(app.profile, hero.id, { expedition_id = run_id, dungeon_id = record.dungeon_id })
        hero.health = record.health
        hero.stress = math.min(100, (hero.stress or 0) + stress)
        local result = profiles.return_from_expedition(app.profile, hero.id, record.outcome, {
            expedition_id = run_id, dungeon_id = record.dungeon_id, room_id = record.room_id,
            cause = record.cause or "Party outcome", gold_reward = gold, experience_awarded = xp,
        })
        if gold > 0 then app.profile.gold = app.profile.gold + gold end
        if record.outcome ~= "dead" then
            for item_id, count in pairs(loot) do profiles.add_item(app.profile, item_id, count) end
        end
        local rank_changed = town_services.apply_expedition_depth(app.profile, record.depth, record.outcome == "extracted")
        local committed = {
            source = "party", source_record = copy(record), operation_id = operation_id,
            expedition_id = run_id, character_id = hero.id, outcome = record.outcome,
            gold_reward = gold, loot = copy(loot), experience_awarded = xp,
            town_rank = app.profile.town_rank, rank_changed = rank_changed,
            injuries = copy(result.injuries or {}),
        }
        app.profile.expedition_results[operation_id] = committed
        app.profile.party_binding = nil
        return committed
    end)
end

function M.tick(app)
    local now = app.clock()
    local due = false
    for _, entry in ipairs(app.profile.roster) do
        if entry.status == "resting" and now >= (entry.unavailable_until or math.huge) then due = true; break end
    end
    if not due then return false, {} end
    return mutate(app, function() return town_services.service_recovery(app.profile, now) end)
end

local function validate_name(name)
    assert(type(name) == "string", "name is required")
    name = name:match("^%s*(.-)%s*$")
    assert(#name >= 2 and #name <= 24 and name:match("^[%a][%a%s%'-]*$"), "name must be 2-24 letters, spaces, apostrophes or hyphens")
    return name
end

function M.founder_recruit(app, candidate_id, chosen_name)
    return mutate(app, function()
        hub_available(app)
        assert(profiles.roster_count(app.profile) == 0 and #(app.profile.memorial or {}) == 0,
            "founder recruitment is only available to a new company")
        local hero, cost = recruitment.recruit_candidate(app.profile, candidate_id)
        profiles.rename(app.profile, hero.id, validate_name(chosen_name))
        hub.select_character(app.profile, hero.id)
        return hero, cost
    end)
end

function M.recruit_and_name(app, candidate_id, chosen_name)
    return mutate(app, function()
        hub_available(app)
        local hero, cost = recruitment.recruit_candidate(app.profile, candidate_id)
        if chosen_name and chosen_name ~= "" then profiles.rename(app.profile, hero.id, validate_name(chosen_name)) end
        return hero, cost
    end)
end

function M.town_sanitarium(app, character_id, action, injury_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "town_sanitarium", {
            character_id = character_id, action = action, injury_id = injury_id,
        }, function()
            return (town_services.sanitarium(app.profile, character_id, action, injury_id, app.clock()))
        end)
    end)
end

function M.town_relieve(app, character_id, service_id, remove_quirk, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "town_relieve", {
            character_id = character_id, service_id = service_id, remove_quirk = remove_quirk or "",
        }, function()
            return (town_services.relieve(app.profile, character_id, service_id, remove_quirk, app.clock()))
        end)
    end)
end

function M.blacksmith_upgrade(app, character_id, slot, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "blacksmith_upgrade", { character_id = character_id, slot = slot }, function()
            return (town_services.blacksmith_upgrade(app.profile, character_id, slot, app.clock()))
        end)
    end)
end

function M.guild_skill(app, character_id, skill_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "guild_skill", { character_id = character_id, skill_id = skill_id }, function()
            return (town_services.guild_skill(app.profile, character_id, skill_id, app.clock()))
        end)
    end)
end

function M.guild_train(app, character_id, stat, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "guild_train", { character_id = character_id, stat = stat }, function()
            return town_services.guild_stat(app.profile, character_id, stat, app.clock())
        end)
    end)
end

function M.hotel_rest(app, character_id, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "hotel_rest", { character_id = character_id }, function()
            return (town_services.begin_hotel_rest(app.profile, character_id, app.clock()))
        end)
    end)
end

function M.upgrade_town_hall(app, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "upgrade_town_hall", {}, function()
            return (town_services.upgrade_town_hall(app.profile))
        end)
    end)
end

function M.wagon_trade(app, action, item_id, amount, operation_id)
    return mutate(app, function()
        hub_available(app)
        return economy_transaction(app, operation_id, "wagon_trade", { action = action, item_id = item_id, amount = amount or 1 }, function()
            return town_services.trade_wagon(app.profile, action, item_id, amount or 1)
        end)
    end)
end

function M.town_status(app)
    M.tick(app)
    return town_services.status(app.profile, app.clock())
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
    M.tick(app)
    return mutate(app, function() hub_available(app); return hub.select_character(app.profile, character_id) end)
end

function M.equip(app, character_id, item_id)
    return mutate(app, function() hub_available(app); return profiles.equip(app.profile, character_id, item_id) end)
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

function M.expedition_options(app)
    return require("game.domain.expedition_modes").list(app.profile.expedition_choice_cycle or 0)
end

function M.start_mode(app, mode_id)
    M.tick(app)
    return mutate(app, function()
        assert(not app.profile.active_expedition, "an expedition is already active")
        assert(not app.profile.party_binding, "leave the party before starting a solo expedition")
        local character_id = assert(app.profile.selected_character_id, "select an adventurer before deployment")
        local modes = require("game.domain.expedition_modes")
        local mode = assert(modes.find(mode_id, app.profile.expedition_choice_cycle or 0), "expedition option is no longer available")
        local session = solo.start(app.profile, character_id, mode.dungeon_id, mode)
        app.profile.active_expedition = session
        app.profile.expedition_choice_cycle = (app.profile.expedition_choice_cycle or 0) + 1
        return session
    end)
end

-- Compatibility entry point: existing callers keep their established finish semantics.
function M.start_expedition(app, dungeon_id)
    M.tick(app)
    return mutate(app, function()
        assert(not app.profile.active_expedition, "an expedition is already active")
        assert(not app.profile.party_binding, "leave the party before starting a solo expedition")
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
    M.tick(app)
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
