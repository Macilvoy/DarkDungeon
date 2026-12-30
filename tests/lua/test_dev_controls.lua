package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local application = require "game.services.application"
local controls = require "game.services.dev_controls"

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

test("keyboard command adapter can complete a solo Catacombs run", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end,
    }
    local app = application.new(adapter)
    assert(controls.execute(app, "recruit"):match("Recruited"))
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    assert(controls.execute(app, "buy_kit"):match("Purchased"))
    assert(controls.execute(app, "start"):match("Started"))
    assert(controls.execute(app, "crypt"):match("Flooded Crypt"))
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    assert(controls.execute(app, "loot"):match("Collected"))
    assert(controls.execute(app, "door"):match("Unlocked"))
    assert(controls.execute(app, "sanctum"):match("Silent Sanctum"))
    assert(controls.execute(app, "interact"):match("Whispering Reliquary"))
    controls.execute(app, "loot")
    assert(controls.execute(app, "extract"):match("Extracted"))
    assert(app.profile.gold == 120) -- 20 gold spent on the disarm kit; 40 earned from objectives
    assert(app.active_run == nil)
    assert(app.profile.roster[1].status == "available")
    assert(controls.status(app):match("workflow=prepared"))
end)

test("keyboard command adapter supports optional hazard handling and blocks invalid actions", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight")
    profiles.equip(profile, hero.id, "rusty_sword")
    profiles.add_item(profile, "disarm_kit", 1)
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end,
    }
    local app = application.new(adapter)
    app.profile = profile
    application.select_character(app, hero.id)
    controls.execute(app, "start")
    controls.execute(app, "ossuary")
    assert(controls.status(app):match("intent=aimed_shot"))
    local enemy_message = controls.execute(app, "attack")
    assert(enemy_message:match("aimed_shot"), "the automatic enemy response should report its telegraphed action")
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    assert(controls.status(app):match("hazard=Collapsing Bone Shelf state=armed"))
    assert(controls.execute(app, "disarm"):match("disarmed"))
    assert(not pcall(controls.execute, app, "sanctum"))
    assert(not pcall(controls.execute, app, "unknown"))
end)


test("player-facing recruitment offers a free first choice and requires explicit selection", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local status = controls.status(app)
    local candidates = application.recruitment_candidates(app)
    assert(#candidates == 3)
    assert(status:match("first_recruitment=true"))
    assert(string.find(status, "candidate=" .. candidates[1].id, 1, true))
    assert(candidates[2].cost == 0)
    local result = controls.execute(app, "recruit_candidate:" .. candidates[2].id)
    assert(result:match("Recruited") and result:match("0 gold"))
    assert(app.profile.roster[1].class_id == candidates[2].class_id)
    assert(application.hub_workflow(app).state == "roster")
    assert(app.profile.selected_character_id == nil, "recruitment must not silently select the new adventurer")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    assert(application.hub_workflow(app).state == "prepared")
    local refreshed = controls.status(app)
    assert(not string.find(refreshed, "candidate=" .. candidates[2].id, 1, true))
end)


test("on-screen travel can return from the crypt to the buried gate", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    controls.execute(app, "crypt")
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    assert(controls.execute(app, "entrance"):match("Buried Gate"))
    assert(app.active_run.room_id == "entrance")
end)

test("on-screen combat resolves the enemy turn automatically and reports its response", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    controls.execute(app, "crypt")
    local before = app.profile.roster[1].health
    local feedback = controls.execute(app, "attack")
    assert(feedback:match("Your attack dealt"), "player action should be described")
    assert(feedback:match("Enemy"), "automatic enemy response should be described")
    assert(app.active_run.combat.state == "player_turn", "enemy turn should finish before the UI returns")
    assert(app.profile.roster[1].health < before, "enemy should actually perform its telegraphed action")
end)

test("dungeon status exposes only forward tile choices and tracks depth", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    local initial = controls.status(app)
    assert(initial:match("depth=1"))
    assert(initial:match("forward_exits=crypt,ossuary"))
    controls.execute(app, "crypt")
    while app.active_run.combat and app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
    end
    local next_tile = controls.status(app)
    assert(next_tile:match("depth=2"))
    assert(next_tile:match("forward_exits=cells,sanctum"))
end)


test("forward branch through the Forgotten Cells rejoins at the exit without backtracking", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    controls.execute(app, "crypt")
    while app.active_run.combat and app.active_run.combat.state ~= "won" do controls.execute(app, "attack") end
    controls.execute(app, "loot")
    controls.execute(app, "cells")
    while app.active_run.combat and app.active_run.combat.state ~= "won" do controls.execute(app, "attack") end
    controls.execute(app, "loot")
    controls.execute(app, "rescue")
    assert(controls.execute(app, "sanctum"):match("Silent Sanctum"))
    local result = application.extract(app, "forward-cells-exit")
    assert(result.outcome == "extracted")
end)

print("All debug control flow tests passed.")

test("keyboard class ability command works in an active encounter", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    controls.execute(app, "crypt")
    local output = controls.execute(app, "ability")
    assert(output:match("shield_bash") and output:match("damage"))
    assert(app.active_run.combat.abilities_used.shield_bash == true)
end)

test("keyboard prototype supports the Forgotten Cells rescue objective", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    controls.execute(app, "start")
    controls.execute(app, "crypt")
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    controls.execute(app, "loot")
    assert(controls.execute(app, "cells"):match("Forgotten Cells"))
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    controls.execute(app, "loot")
    assert(controls.execute(app, "rescue"):match("Freed"))
    assert(app.active_run.objectives.rescue_prisoner == true)
end)

test("keyboard prototype can launch and complete the Drowned Chapel boss objective", function()
    local stored
    local adapter = { save = function(key, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    controls.execute(app, "recruit")
    controls.execute(app, "select_character:" .. app.profile.roster[1].id)
    local hero = app.profile.roster[1]
    profiles.equip(app.profile, hero.id, "rusty_sword")
    profiles.equip(app.profile, hero.id, "leather_armor")
    application.save(app)
    controls.execute(app, "start_chapel")
    application.resolve_hazard(app, "trigger")
    controls.execute(app, "choir")
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    controls.execute(app, "discover")
    controls.execute(app, "sanctuary")
    while app.active_run.combat.state ~= "won" do
        controls.execute(app, "attack")
        if app.active_run.combat.state == "enemy_turn" then controls.execute(app, "enemy") end
    end
    assert(controls.execute(app, "silence_bell"):match("Silenced"))
    assert(app.active_run.objectives.defeat_drowned_prior == true)
end)

-- Run the headless touch path in the same CI step as the command tests.
dofile("tests/lua/test_portrait.lua")
