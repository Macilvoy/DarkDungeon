package.path = "./?.lua;./?/init.lua;" .. package.path
local application = require "game.services.application"
local profiles = require "game.services.profile"
local characters = require "game.domain.character"

local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end

test("hub workflow exposes onboarding, roster, prepared, and expedition states", function()
    local stored
    local adapter = {
        save = function(key, value) stored = value; return true end,
        load = function() return stored end,
    }
    local app = application.new(adapter)
    local workflow = application.hub_workflow(app)
    assert(workflow.state == "recruitment")
    assert(workflow.can_recruit and not workflow.can_start_expedition)
    assert(workflow.can_view_memorial)

    local candidates = application.recruitment_candidates(app)
    local hero = application.recruit_candidate(app, candidates[1].id)
    workflow = application.hub_workflow(app)
    assert(workflow.state == "roster")
    assert(workflow.can_manage_roster and workflow.can_select_character)
    assert(not workflow.can_start_expedition)

    application.select_character(app, hero.id)
    workflow = application.hub_workflow(app)
    assert(workflow.state == "prepared")
    assert(workflow.selected_character_id == hero.id)
    assert(workflow.can_start_expedition)

    local run = application.start_expedition(app, "catacombs")
    workflow = application.hub_workflow(app)
    assert(workflow.state == "expedition")
    assert(workflow.active_expedition_id == run.id)
    assert(not workflow.can_recruit and not workflow.can_manage_roster)
    assert(not workflow.can_start_expedition)

    application.retreat(app, "workflow-retreat")
    workflow = application.hub_workflow(app)
    assert(workflow.state == "prepared")
    assert(workflow.selected_character_id == hero.id)
    assert(workflow.can_start_expedition)
end)

test("hub workflow falls back to roster when the selected character is no longer available", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight")
    profiles.recruit(profile, "Oren", "rogue")
    profile.selected_character_id = hero.id
    hero.status = "dead"
    local workflow = require("game.services.hub").workflow_snapshot(profile)
    assert(workflow.state == "roster")
    assert(workflow.selected_character_id == nil)
    assert(not workflow.can_start_expedition)
end)

test("roster cap disables recruitment without hiding memorial access", function()
    local profile = profiles.new()
    for index = 1, 8 do profiles.recruit(profile, "Adventurer " .. tostring(index), "knight") end
    local workflow = require("game.services.hub").workflow_snapshot(profile)
    assert(workflow.state == "roster")
    assert(not workflow.can_recruit)
    assert(workflow.can_view_memorial)
end)

test("training hall upgrades persistently reduce training costs", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight")
    local hub = require "game.services.hub"
    local cost, level = hub.upgrade_facility(profile, "training_hall")
    assert(cost == 50 and level == 1 and profile.facilities.training_hall == 1)
    assert(hub.train(profile, hero.id, "power") == 22)
    profile.gold = profile.gold + 100
    local second_cost, second_level = hub.upgrade_facility(profile, "training_hall")
    assert(second_cost == 100 and second_level == 2)
    assert(hub.train(profile, hero.id, "defense") == 20)
    assert(not pcall(hub.upgrade_facility, profile, "training_hall"))
    profiles.validate(profile)
end)

test("injuries reduce maximum health until treated at the hub", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight")
    hero.health = 5
    assert(characters.add_injury(hero, "wounded"))
    assert(not characters.add_injury(hero, "wounded"), "the same injury must not stack")
    assert(hero.stats.max_health == 28 and hero.health == 5)
    local hub = require "game.services.hub"
    assert(hub.workflow_snapshot(profile).can_treat_injuries)
    assert(hub.treat_injury(profile, hero.id, "wounded") == 30)
    assert(hero.stats.max_health == 32 and hero.health == 5)
    assert(#hero.injuries == 0)
    assert(not pcall(hub.treat_injury, profile, hero.id, "wounded"))
    assert(profile.gold == 70)
    profiles.validate(profile)
end)

print("All hub workflow tests passed.")
