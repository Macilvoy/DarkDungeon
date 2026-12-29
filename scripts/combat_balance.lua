local profiles = require "game.services.profile"
local solo = require "game.services.solo_run"
local M = {}
local LOADOUTS = {
    { id = "none", items = {} },
    { id = "rusty_sword", items = { "rusty_sword" } },
    { id = "leather_armor", items = { "leather_armor" } },
    { id = "rusty_sword_leather", items = { "rusty_sword", "leather_armor" } },
    { id = "iron_sword_leather", items = { "iron_sword", "leather_armor" } },
}
local ENCOUNTERS = { "crypt", "ossuary", "cells" }
local HEALTH_RATIOS = { 1, 0.5, 0.25 }
local BANDAGE_COUNTS = { 0, 1, 2 }
local ANTIDOTE_COUNTS = { 0, 1 }

local function run_scenario(class_id, encounter_room, loadout, health_ratio, bandages, antidotes, scenario_id)
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Balance " .. class_id, class_id)
    for _, item_id in ipairs(loadout.items) do
        if item_id == "iron_sword" then profiles.add_item(profile, item_id, 1) end
        profiles.equip(profile, hero.id, item_id)
    end
    hero.health = math.max(1, math.floor(hero.stats.max_health * health_ratio))
    profile.inventory.bandage = bandages
    profile.inventory.antidote = antidotes
    local run = solo.start(profile, hero.id, "catacombs")
    solo.move(run, encounter_room)
    local actions, action_limit, defends, ability_used = 0, 40, 0, false
    while run.state == "active" and run.combat.state ~= "won" and actions < action_limit do
        if run.combat.state == "player_turn" then
            local statuses = run.combat.statuses or {}
            local cleric_ready = hero.class_id ~= "cleric" or hero.health < hero.stats.max_health or statuses.bleeding or statuses.poison or statuses.weakened
            if not ability_used and cleric_ready then
                solo.use_ability(profile, run)
                ability_used = true
                actions = actions + 1
            else
            local bleeding = run.combat.statuses and run.combat.statuses.bleeding
            local poisoned = run.combat.statuses and run.combat.statuses.poison
            if poisoned and (profile.inventory.antidote or 0) > 0 then
                solo.use_antidote(profile, run)
            elseif profile.inventory.bandage > 0 and hero.health < hero.stats.max_health
                and (bleeding or hero.health <= math.floor(hero.stats.max_health * 0.4)) then
                solo.use_bandage(profile, run)
            elseif run.combat.enemy.intent ~= "strike" and hero.health <= math.floor(hero.stats.max_health * 0.7) then
                solo.defend(profile, run)
                defends = defends + 1
            else
                solo.player_attack(profile, run)
            end
            actions = actions + 1
            end
        elseif run.combat.state == "enemy_turn" then
            solo.enemy_attack(profile, run)
            actions = actions + 1
        else
            error("unexpected combat state: " .. tostring(run.combat.state))
        end
    end
    assert(actions < action_limit, string.format("combat exceeded action limit: %s/%s/%s health=%d bandages=%d", class_id, encounter_room, loadout.id, hero.health, bandages))
    if run.state == "active" then solo.retreat(profile, run, "balance-" .. tostring(scenario_id)) end
    profiles.validate(profile)
    return {
        class_id = class_id, encounter = encounter_room, loadout = loadout.id,
        health_ratio = health_ratio, starting_bandages = bandages, starting_antidotes = antidotes,
        outcome = hero.status == "dead" and "death" or "survived",
        actions = actions, remaining_health = hero.health,
        bandages_used = bandages - (profile.inventory.bandage or 0),
        antidotes_used = antidotes - (profile.inventory.antidote or 0), defends = defends, ability_used = ability_used,
    }
end

function M.run()
    local classes = require "game.domain.classes"
    local report = { total = 0, wins = 0, deaths = 0, max_actions = 0, defends = 0, by_class = {}, by_encounter = {}, rows = {} }
    local scenario_id = 0
    for _, encounter_room in ipairs(ENCOUNTERS) do
        report.by_encounter[encounter_room] = { total = 0, wins = 0, deaths = 0, max_actions = 0, defends = 0 }
        for _, class_id in ipairs(classes.list()) do
            report.by_class[class_id] = report.by_class[class_id] or { total = 0, wins = 0, deaths = 0, max_actions = 0, defends = 0 }
            for _, loadout in ipairs(LOADOUTS) do
                for _, health_ratio in ipairs(HEALTH_RATIOS) do
                    for _, bandages in ipairs(BANDAGE_COUNTS) do
                        for _, antidotes in ipairs(ANTIDOTE_COUNTS) do
                            scenario_id = scenario_id + 1
                            local row = run_scenario(class_id, encounter_room, loadout, health_ratio, bandages, antidotes, scenario_id)
                            table.insert(report.rows, row)
                            report.total = report.total + 1
                            report.defends = report.defends + row.defends
                            local class_stats = report.by_class[class_id]
                            local encounter_stats = report.by_encounter[encounter_room]
                            class_stats.total = class_stats.total + 1
                            encounter_stats.total = encounter_stats.total + 1
                            class_stats.defends = class_stats.defends + row.defends
                            encounter_stats.defends = encounter_stats.defends + row.defends
                            if row.outcome == "survived" then
                                report.wins = report.wins + 1
                                class_stats.wins = class_stats.wins + 1
                                encounter_stats.wins = encounter_stats.wins + 1
                            else
                                report.deaths = report.deaths + 1
                                class_stats.deaths = class_stats.deaths + 1
                                encounter_stats.deaths = encounter_stats.deaths + 1
                            end
                            report.max_actions = math.max(report.max_actions, row.actions)
                            class_stats.max_actions = math.max(class_stats.max_actions, row.actions)
                            encounter_stats.max_actions = math.max(encounter_stats.max_actions, row.actions)
                        end
                    end
                end
            end
        end
    end
    return report
end

function M.format_summary(report)
    local lines = { "Deterministic Catacombs combat balance sweep", "Encounter | Scenarios | Survived | Deaths | Max actions | Defends" }
    for _, encounter in ipairs(ENCOUNTERS) do
        local row = report.by_encounter[encounter]
        table.insert(lines, string.format("%s | %d | %d | %d | %d | %d", encounter, row.total, row.wins, row.deaths, row.max_actions, row.defends or 0))
    end
    table.insert(lines, "Class | Scenarios | Survived | Deaths | Max actions | Defends")
    for _, class_id in ipairs({ "knight", "rogue", "cleric" }) do
        local row = report.by_class[class_id]
        table.insert(lines, string.format("%s | %d | %d | %d | %d | %d", class_id, row.total, row.wins, row.deaths, row.max_actions, row.defends))
    end
    table.insert(lines, string.format("TOTAL | %d | %d | %d | %d | %d", report.total, report.wins, report.deaths, report.max_actions, report.defends))
    table.insert(lines, "Matrix: three encounters, five equipment loadouts, three starting-health levels, zero to two bandages, and zero or one antidote.")
    return table.concat(lines, "\n")
end

function M.format_rows(report)
    local lines = { "encounter,class,loadout,health_ratio,bandages,antidotes,outcome,actions,remaining_health,bandages_used,antidotes_used,defends" }
    for _, row in ipairs(report.rows) do
        table.insert(lines, table.concat({
            row.encounter, row.class_id, row.loadout, tostring(row.health_ratio), tostring(row.starting_bandages), tostring(row.starting_antidotes),
            row.outcome, tostring(row.actions), tostring(row.remaining_health), tostring(row.bandages_used), tostring(row.antidotes_used), tostring(row.defends)
        }, ","))
    end
    return table.concat(lines, "\n")
end

local module_name = ...
if module_name == nil or module_name == "--full" then
    local report = M.run()
    print(M.format_summary(report))
    if arg and arg[1] == "--full" then print(M.format_rows(report)) end
end
return M
