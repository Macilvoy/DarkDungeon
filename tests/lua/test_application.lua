package.path = "./?.lua;./?/init.lua;" .. package.path
local application = require "game.services.application"
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end

test("application saves and resumes an active solo expedition", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero, recruitment_cost = application.recruit_candidate(app, candidates[1].id)
    assert(recruitment_cost == 0)
    application.select_character(app, hero.id)
    application.equip(app, hero.id, "rusty_sword")
    local run = application.start_expedition(app, "catacombs")
    assert(run.state == "active" and app.profile.roster[1].status == "deployed")
    assert(not pcall(application.recruitment_candidates, app))
    assert(not pcall(application.recruit_candidate, app, "candidate-1-rogue"))
    assert(not pcall(application.rename, app, hero.id, "Changed During Expedition"))
    application.move(app, "crypt")
    application.player_attack(app)
    assert(app.active_run.combat.state == "enemy_turn")

    local resumed = application.new(adapter)
    assert(resumed.active_run.id == run.id)
    assert(resumed.active_run.room_id == "crypt")
    assert(resumed.active_run.combat.state == "enemy_turn")
    assert(resumed.active_run.objectives.silence_grave_watcher == false)
    application.enemy_attack(resumed)
    while resumed.active_run.combat.state ~= "won" do
        application.player_attack(resumed)
        if resumed.active_run.combat.state == "enemy_turn" then application.enemy_attack(resumed) end
    end
    assert(resumed.active_run.objectives.silence_grave_watcher == true)
    application.collect_room_loot(resumed)
    assert(application.open_door(resumed, "sanctum"))
    local after_unlock = application.new(adapter)
    assert(after_unlock.active_run.unlocked_doors.sanctum == true)
    resumed = after_unlock
    application.move(resumed, "sanctum")
    application.collect_room_loot(resumed)
    local result = application.extract(resumed, "app-extract-1")
    assert(result.outcome == "extracted")
    assert(resumed.active_run == nil and resumed.profile.active_expedition == nil)
    assert(resumed.profile.roster[1].status == "available")

    local loaded = application.new(adapter)
    assert(loaded.active_run == nil)
    assert(loaded.profile.roster[1].status == "available")
    assert(loaded.profile.inventory.bandage == 3)
    assert((loaded.profile.inventory.crypt_key or 0) == 0)
    local history = application.character_history(loaded, hero.id)
    assert(history[#history].type == "extracted")
    assert(#application.memorial_entries(loaded) == 0)
end)

test("guard action persists across application reload", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[2].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "catacombs")
    application.move(app, "ossuary")
    assert(app.active_run.combat.enemy.intent == "aimed_shot")
    application.defend(app)
    local resumed = application.new(adapter)
    assert(resumed.active_run.combat.guarding == true)
    local damage, state = application.enemy_attack(resumed)
    assert(damage == 5 and state == "player_turn")
    assert(resumed.active_run.combat.enemy.intent == "strike")
    while resumed.active_run.combat.state ~= "won" do
        application.player_attack(resumed)
        if resumed.active_run.combat.state == "enemy_turn" then application.enemy_attack(resumed) end
    end
    application.retreat(resumed, "app-guard-retreat")
end)


test("bleeding death through application clears the active expedition", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[2].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "catacombs")
    application.move(app, "ossuary")
    application.player_attack(app)
    application.enemy_attack(app)
    assert(app.active_run.combat.statuses.bleeding)
    hero = app.profile.roster[1]
    hero.health = 1
    application.save(app)
    local _, state, death = application.player_attack(app)
    assert(state == "player_down" and death.cause == "Died from bleeding")
    assert(app.active_run == nil and app.profile.active_expedition == nil)
    assert(app.profile.memorial[1].cause == "Died from bleeding")
end)

test("Ossuary discovery objective persists across application reload", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "catacombs")
    application.move(app, "ossuary")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    assert(application.discover(app):match("feeding"))
    local resumed = application.new(adapter)
    assert(resumed.active_run.objectives.discover_ossuary == true)
    application.retreat(resumed, "discovery-objective-retreat")
end)

test("legacy active combat saves without intent metadata still resolve", function()
    local stored = {
        version = 7, next_character_id = 2, next_expedition_id = 2,
        roster = {}, memorial = {}, inventory = {}, gold = 100, expedition_results = {},
        recruitment_cycle = 0, recruitment_candidates = {}
    }
    local profiles = require "game.services.profile"
    local hero = profiles.recruit(stored, "Legacy", "knight")
    hero.status = "deployed"
    stored.active_expedition = {
        id = "expedition-legacy", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "crypt", state = "active", objectives = { silence_grave_watcher = false },
        unlocked_doors = {}, hazards = {},
        combat = {
            enemy = { id = "grave_watcher", name = "Grave Watcher", health = 10, power = 5, defense = 1 },
            state = "enemy_turn", rounds = 0, log = {}
        }
    }
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local damage, state = application.enemy_attack(app)
    assert(damage == 1 and state == "player_turn")
end)

test("Ossuary hazard disarm state survives application reload", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.buy_item(app, "disarm_kit", 1)
    application.start_expedition(app, "catacombs")
    application.move(app, "ossuary")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    assert(application.inspect_hazard(app).state == "armed")
    assert(application.resolve_hazard(app, "disarm").status == "disarmed")
    local resumed = application.new(adapter)
    assert(resumed.active_run.hazards.ossuary == "disarmed")
    application.collect_room_loot(resumed)
    application.retreat(resumed, "app-ossuary-retreat")
    assert(resumed.profile.inventory.iron_sword == 1)
end)


test("antidote use and poison state survive application reload", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[2].id)
    application.select_character(app, hero.id)
    application.buy_item(app, "antidote", 1, "buy-antidote-001")
    application.start_expedition(app, "catacombs")
    application.move(app, "ossuary")
    app.active_run.combat.enemy.health = 100
    for _ = 1, 2 do application.defend(app); application.enemy_attack(app) end
    assert(app.active_run.combat.enemy.intent == "brace")
    application.player_attack(app)
    application.enemy_attack(app)
    assert(app.active_run.combat.enemy.intent == "poison_shot")
    application.player_attack(app)
    application.enemy_attack(app)
    local resumed = application.new(adapter)
    assert(resumed.active_run.combat.statuses.poison.turns == 3)
    assert(application.use_antidote(resumed))
    assert(resumed.active_run.combat.statuses.poison == nil)
    assert(resumed.profile.inventory.antidote == nil)
    resumed.active_run.combat.enemy.health = 1
    resumed.active_run.combat.enemy.intent = "brace"
    application.enemy_attack(resumed)
    application.player_attack(resumed)
    assert(resumed.active_run.combat.state == "won")
    application.retreat(resumed, "application-antidote-retreat")
end)

test("failed persistence rolls back the in-memory profile mutation", function()
    local stored
    local fail = false
    local adapter = {
        save = function(key, value)
            if fail then return false end
            stored = copy(value)
            return true
        end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    application.recruit_candidate(app, candidates[2].id)
    fail = true
    assert(not pcall(application.recruit_candidate, app, candidates[1].id))
    assert(#app.profile.roster == 1)
    assert(app.profile.next_character_id == 2)
end)

test("economy operation IDs prevent duplicate purchases and training across reloads", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    local base_power, before_gold = hero.stats.power, app.profile.gold
    assert(application.buy_item(app, "bandage", 2, "purchase-bandages-001") == 20)
    local resumed = application.new(adapter)
    assert(application.buy_item(resumed, "bandage", 2, "purchase-bandages-001") == 20)
    assert(resumed.profile.gold == before_gold - 20 and resumed.profile.inventory.bandage == 4)
    assert(not pcall(application.buy_item, resumed, "bandage", 3, "purchase-bandages-001"))
    assert(application.train(resumed, hero.id, "power", "training-power-001") == 25)
    assert(resumed.profile.roster[1].stats.power == base_power + 1)
    local loaded = application.new(adapter)
    assert(application.train(loaded, hero.id, "power", "training-power-001") == 25)
    assert(loaded.profile.roster[1].stats.power == base_power + 1)
    assert(not pcall(application.train, loaded, hero.id, "defense", "training-power-001"))
    local count = 0; for _ in pairs(loaded.profile.economy_transactions) do count = count + 1 end
    assert(count == 2)
end)

test("training hall upgrades are replay-safe and persist their training discount", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    local base_power = hero.stats.power
    assert(application.upgrade_facility(app, "training_hall", "upgrade-training-hall-001") == 50)
    local resumed = application.new(adapter)
    assert(resumed.profile.facilities.training_hall == 1 and resumed.profile.gold == 50)
    assert(application.upgrade_facility(resumed, "training_hall", "upgrade-training-hall-001") == 50)
    assert(resumed.profile.gold == 50 and resumed.profile.facilities.training_hall == 1)
    assert(application.train(resumed, hero.id, "power", "training-after-hall-001") == 22)
    assert(resumed.profile.roster[1].stats.power == base_power + 1)
    local loaded = application.new(adapter)
    assert(loaded.profile.facilities.training_hall == 1)
    assert(application.train(loaded, hero.id, "power", "training-after-hall-001") == 22)
    assert(loaded.profile.roster[1].stats.power == base_power + 1)
    assert(not pcall(application.upgrade_facility, loaded, "unknown_facility", "upgrade-invalid-001"))
end)

test("invalid active expedition save is rejected rather than silently discarded", function()
    local stored = {
        version = 1, next_character_id = 2, next_expedition_id = 2,
        roster = {}, memorial = {}, inventory = {}, gold = 0, expedition_results = {},
        active_expedition = { id = "bad", character_id = "missing", state = "active" }
    }
    local adapter = { save = function() return true end, load = function() return copy(stored) end }
    assert(not pcall(application.new, adapter))
end)

print("All application/session tests passed.")

test("class ability usage persists across reload and cannot be replayed", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "catacombs")
    application.move(app, "crypt")
    local amount, state, result = application.use_ability(app)
    assert(amount > 0 and state == "enemy_turn" and result.ability_id == "shield_bash")
    local resumed = application.new(adapter)
    assert(resumed.active_run.combat.abilities_used.shield_bash == true)
    application.enemy_attack(resumed)
    assert(not pcall(application.use_ability, resumed), "used ability must remain unavailable after reload")
    resumed.active_run.combat.enemy.health = 1
    application.player_attack(resumed)
    application.retreat(resumed, "persisted-ability-retreat")
end)

test("injury treatment is replay-safe and persists through the application service", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    hero.health = 5
    require("game.domain.character").add_injury(hero, "wounded")
    application.save(app)
    assert(application.treat_injury(app, hero.id, "wounded", "treat-wound-1") == 30)
    assert(app.profile.gold == 70 and hero.stats.max_health == 32)
    assert(application.treat_injury(app, hero.id, "wounded", "treat-wound-1") == 30)
    assert(app.profile.gold == 70, "replaying treatment must not charge twice")
    local loaded = application.new(adapter)
    assert(#loaded.profile.roster[1].injuries == 0)
    assert(loaded.profile.gold == 70)
end)

test("prisoner rescue objective persists across application reload", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "catacombs")
    application.move(app, "crypt")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    application.collect_room_loot(app)
    application.move(app, "cells")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    application.collect_room_loot(app)
    application.interact(app, "free_prisoner")
    local resumed = application.new(adapter)
    assert(resumed.active_run.objectives.rescue_prisoner == true)
    assert(resumed.active_run.interactions.free_prisoner == true)
    application.retreat(resumed, "rescue-objective-retreat")
end)

test("Drowned Chapel boss and bell progress survive application reload", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.equip(app, hero.id, "rusty_sword")
    application.equip(app, hero.id, "leather_armor")
    application.start_expedition(app, "drowned_chapel")
    application.resolve_hazard(app, "trigger")
    application.move(app, "choir")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    application.discover(app)
    application.move(app, "sanctuary")
    while app.active_run.combat.state ~= "won" do
        application.player_attack(app)
        if app.active_run.combat.state == "enemy_turn" then application.enemy_attack(app) end
    end
    application.interact(app, "silence_bell")
    local resumed = application.new(adapter)
    assert(resumed.active_run.objectives.defeat_drowned_prior == true)
    assert(resumed.active_run.objectives.silence_chapel_bell == true)
    application.extract(resumed, "drowned-chapel-reload-extract")
end)

test("facility upgrades and discounted purchases are replay-safe", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    assert(application.upgrade_facility(app, "blacksmith", "smith-upgrade-1") == 50)
    assert(application.buy_item(app, "bandage", 2, "smith-bandage-purchase-1") == 18)
    assert(application.buy_item(app, "bandage", 2, "smith-bandage-purchase-1") == 18)
    assert(app.profile.gold == 32 and app.profile.inventory.bandage == 4)
    local resumed = application.new(adapter)
    assert(resumed.profile.facilities.blacksmith == 1)
    assert(resumed.profile.gold == 32 and resumed.profile.inventory.bandage == 4)
end)

test("pending trap poison survives application reload before an encounter", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    application.select_character(app, hero.id)
    application.start_expedition(app, "drowned_chapel")
    local hazard = application.resolve_hazard(app, "trigger")
    assert(hazard.pending_status == "poison")
    local resumed = application.new(adapter)
    assert(resumed.active_run.pending_statuses.poison.turns == 3)
    application.move(resumed, "choir")
    assert(resumed.active_run.combat.statuses.poison.turns == 3)
    application.player_attack(resumed)
    assert(resumed.active_run.combat.statuses.poison.turns == 2)
    application.enemy_attack(resumed)
    resumed.active_run.combat.enemy.health = 1
    application.player_attack(resumed)
    application.retreat(resumed, "pending-poison-retreat")
end)
