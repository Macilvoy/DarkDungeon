package.path = "./?.lua;./?/init.lua;" .. package.path
local application = require "game.services.application"
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function expect(condition, message)
    assert(condition, message)
end
local stored
local adapter = {
    save = function(key, value) stored = copy(value); return true end,
    load = function() return copy(stored) end,
}
local app = application.new(adapter)
local candidates = application.recruitment_candidates(app)
local hero = application.recruit_candidate(app, candidates[1].id)
application.rename(app, hero.id, "Mara the Steadfast")
application.equip(app, hero.id, "rusty_sword")
application.equip(app, hero.id, "leather_armor")
application.select_character(app, hero.id)
local run = application.start_expedition(app, "catacombs")
local function resolve_encounter()
    local ability_used = false
    while app.active_run and app.active_run.combat and app.active_run.combat.state ~= "won" do
        if not ability_used then
            application.use_ability(app)
            ability_used = true
        else
            application.player_attack(app)
        end
        if app.active_run and app.active_run.combat and app.active_run.combat.state == "enemy_turn" then
            application.enemy_attack(app)
        end
    end
    expect(app.active_run ~= nil, "adventurer must survive the encounter")
end
application.move(app, "crypt")
resolve_encounter()
application.collect_room_loot(app)
application.move(app, "ossuary")
resolve_encounter()
application.discover(app)
application.resolve_hazard(app, "trigger")
application.collect_room_loot(app)
application.move(app, "crypt")
application.move(app, "cells")
resolve_encounter()
application.collect_room_loot(app)
application.interact(app, "free_prisoner")
application.move(app, "crypt")
application.open_door(app, "sanctum")
application.move(app, "sanctum")
application.interact(app, "seal_reliquary")
application.collect_room_loot(app)
hero.health = 5
local result = application.extract(app, "vertical-slice-extraction")
expect(result.outcome == "extracted" and result.gold_reward == 90, "all Catacombs objectives should reward only after extraction")
expect(result.objectives.recover_iron_sword and result.objectives.discover_ossuary and result.objectives.rescue_prisoner and result.objectives.seal_reliquary, "all optional objectives should be recorded")
local has_wounded = false
for _, injury in ipairs(hero.injuries) do if injury == "wounded" then has_wounded = true end end
expect(has_wounded and hero.stats.max_health == 28, "critical extraction should leave a persistent injury alongside the permanent hazard injury")
expect(app.profile.gold == 190, "objective rewards should update the profile")
expect(application.upgrade_facility(app, "infirmary", "vertical-infirmary-upgrade") == 50, "Infirmary upgrade should be replay-safe")
expect(application.treat_injury(app, hero.id, "wounded", "vertical-injury-treatment") == 27, "Infirmary should discount treatment")
local resumed = application.new(adapter)
local restored = resumed.profile.roster[1]
expect(restored.name == "Mara the Steadfast" and restored.trait_id == hero.trait_id, "identity and trait should persist")
expect(#restored.injuries == 1 and restored.injuries[1] == "lost_arm" and restored.stats.max_health == 32 and restored.health == 5,
    "treatment should remove Wounded while preserving the permanent limb loss and current health")
expect(resumed.profile.gold == 113 and resumed.profile.facilities.infirmary == 1, "economy and facility progression should persist")
print("PASS complete Catacombs vertical slice: recruit, prepare, explore, fight, rescue, extract, injure, treat, save, and reload")
