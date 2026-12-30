local dungeons = require "game.domain.dungeons"
local M = {}
local CURRENT_VERSION = 21
local function migrate_to_v2(profile)
    if profile.next_expedition_id == nil then profile.next_expedition_id = 1 end
    if profile.expedition_results == nil then profile.expedition_results = {} end
    profile.version = 2
end
local function migrate_to_v3(profile)
    local run = profile.active_expedition
    if run and type(run.objectives) ~= "table" then
        run.objectives = {}
        local dungeon = assert(dungeons.get(run.dungeon_id), "active expedition references an unknown dungeon")
        for objective_id, definition in pairs(dungeon.objectives or {}) do
            local completed = false
            if definition.type == "defeat_enemy" then
                completed = (run.encounter_wins or 0) > 0
                if not completed and run.combat and run.combat.state == "won" then
                    completed = run.combat.enemy and run.combat.enemy.id == definition.enemy_id or false
                end
            elseif definition.type == "collect_item" then
                completed = (run.loot and run.loot[definition.item_id] or 0) >= (definition.count or 1)
            elseif definition.type == "discover_room" then
                completed = run.discovered and run.discovered[definition.room_id] == true or false
            end
            run.objectives[objective_id] = completed
        end
    end
    profile.version = 3
end
local function migrate_to_v4(profile)
    local run = profile.active_expedition
    if run and type(run.unlocked_doors) ~= "table" then
        run.unlocked_doors = {}
        if run.visited and run.visited.sanctum then run.unlocked_doors.sanctum = true end
    end
    profile.version = 4
end
local function migrate_to_v5(profile)
    if profile.recruitment_cycle == nil then profile.recruitment_cycle = 0 end
    if type(profile.recruitment_candidates) ~= "table" then profile.recruitment_candidates = {} end
    profile.version = 5
end
local function migrate_to_v6(profile)
    for _, entry in ipairs(profile.roster or {}) do
        if type(entry.history) ~= "table" then entry.history = {} end
    end
    for _, record in ipairs(profile.memorial or {}) do
        if type(record.history) ~= "table" then record.history = {} end
        if record.cause == nil then record.cause = "Unknown" end
    end
    profile.version = 6
end
local function migrate_to_v7(profile)
    local run = profile.active_expedition
    if run and type(run.hazards) ~= "table" then
        run.hazards = {}
        if run.visited and run.visited.ossuary then run.hazards.ossuary = "disarmed" end
    end
    profile.version = 7
end
local function migrate_to_v8(profile)
    local run = profile.active_expedition
    if run then
        if type(run.visited) ~= "table" then run.visited = {} end
        if type(run.discovered) ~= "table" then run.discovered = {} end
        if type(run.collected_rooms) ~= "table" then run.collected_rooms = {} end
        if type(run.loot) ~= "table" then run.loot = {} end
        if type(run.hazards) ~= "table" then run.hazards = {} end
        if type(run.objectives) == "table" and run.objectives.discover_ossuary == nil then
            run.objectives.discover_ossuary = run.discovered.ossuary == true
        end
    end
    profile.version = 8
end
local function migrate_to_v9(profile)
    local run = profile.active_expedition
    if run then
        if type(run.interactions) ~= "table" then run.interactions = {} end
        local dungeon = assert(dungeons.get(run.dungeon_id), "active expedition references an unknown dungeon")
        run.objectives = type(run.objectives) == "table" and run.objectives or {}
        for objective_id in pairs(dungeon.objectives or {}) do
            if run.objectives[objective_id] == nil then run.objectives[objective_id] = false end
        end
    end
    profile.version = 9
end
local function migrate_to_v10(profile)
    if type(profile.economy_transactions) ~= "table" then profile.economy_transactions = {} end
    profile.version = 10
end
local function migrate_to_v11(profile)
    if type(profile.facilities) ~= "table" then profile.facilities = {} end
    if profile.facilities.training_hall == nil then profile.facilities.training_hall = 0 end
    profile.version = 11
end
local function migrate_to_v12(profile)
    for _, entry in ipairs(profile.roster or {}) do
        if type(entry.injuries) ~= "table" then entry.injuries = {} end
    end
    profile.version = 12
end
local function migrate_to_v13(profile)
    for _, entry in ipairs(profile.roster or {}) do
        if entry.trait_id == nil then entry.trait_id = "unremarkable" end
    end
    for _, candidate in ipairs(profile.recruitment_candidates or {}) do
        if candidate.trait_id == nil then candidate.trait_id = "unremarkable" end
    end
    profile.version = 13
end
local function migrate_to_v14(profile)
    local run = profile.active_expedition
    if run then
        local dungeon = assert(dungeons.get(run.dungeon_id), "active expedition references an unknown dungeon")
        run.objectives = type(run.objectives) == "table" and run.objectives or {}
        for objective_id in pairs(dungeon.objectives or {}) do
            if run.objectives[objective_id] == nil then run.objectives[objective_id] = false end
        end
    end
    profile.version = 14
end
local function migrate_to_v15(profile)
    local run = profile.active_expedition
    if run then
        run.defeated_enemies = type(run.defeated_enemies) == "table" and run.defeated_enemies or {}
        if run.combat and run.combat.state == "won" then
            local room = dungeons.get(run.dungeon_id).rooms[run.room_id]
            if room and room.enemy then run.defeated_enemies[run.room_id] = true end
        end
    end
    profile.version = 15
end
local function migrate_to_v16(profile)
    local run = profile.active_expedition
    if run then
        local dungeon = assert(dungeons.get(run.dungeon_id), "active expedition references an unknown dungeon")
        run.objectives = type(run.objectives) == "table" and run.objectives or {}
        for objective_id in pairs(dungeon.objectives or {}) do
            if run.objectives[objective_id] == nil then run.objectives[objective_id] = false end
        end
    end
    profile.version = 16
end
local function migrate_to_v17(profile)
    local run = profile.active_expedition
    if run then run.pending_statuses = type(run.pending_statuses) == "table" and run.pending_statuses or {} end
    profile.version = 17
end
local function migrate_to_v18(profile)
    for _, record in ipairs(profile.memorial or {}) do
        if record.trait_id == nil then record.trait_id = "unremarkable" end
        if type(record.final_stats) ~= "table" then record.final_stats = {} end
        if type(record.equipment) ~= "table" then record.equipment = {} end
        if type(record.injuries) ~= "table" then record.injuries = {} end
    end
    profile.version = 18
end
local function migrate_to_v19(profile)
    local town = require "game.domain.town"
    profile.deepest_depth = type(profile.deepest_depth) == "number" and profile.deepest_depth or 0
    profile.town_rank = town.rank_for_depth(profile.deepest_depth).id
    profile.facilities = type(profile.facilities) == "table" and profile.facilities or {}
    if profile.facilities.town_hall == nil then profile.facilities.town_hall = 0 end
    for _, entry in ipairs(profile.roster or {}) do
        entry.quirk_id = entry.quirk_id or "homesick"
        entry.banked_experience = entry.banked_experience or 0
        entry.stress = entry.stress or 0
        entry.skills = type(entry.skills) == "table" and entry.skills or {}
        entry.gear_upgrades = type(entry.gear_upgrades) == "table" and entry.gear_upgrades or {}
        if entry.status == "resting" and type(entry.unavailable_until) ~= "number" then
            entry.status = "available"
        end
    end
    profile.version = 19
end
local function migrate_to_v20(profile)
    profile.expedition_choice_cycle = type(profile.expedition_choice_cycle) == "number" and profile.expedition_choice_cycle or 0
    local run = profile.active_expedition
    if run then
        -- Runs created before finish modes keep their original reachable-exit rules.
        run.mode_id = run.mode_id or "legacy"
        run.finish_type = run.finish_type or "legacy"
    end
    profile.version = 20
end
local function migrate_to_v21(profile)
    -- Existing saves retain their earned rank; future ranks accumulate successful depth.
    profile.town_progress_depth = type(profile.town_progress_depth) == "number"
        and profile.town_progress_depth or (profile.deepest_depth or 0)
    local town = require "game.domain.town"
    profile.town_rank = town.rank_for_depth(profile.town_progress_depth).id
    local run = profile.active_expedition
    if run then
        run.town_rank = run.town_rank or profile.town_rank
        run.expedition_number = run.expedition_number or tonumber((run.id or ""):match("(%d+)$")) or 1
    end
    profile.version = 21
end
function M.migrate(profile)
    assert(type(profile) == "table", "save profile must be a table")
    local changed = false
    while profile.version ~= CURRENT_VERSION do
        if profile.version == 1 then migrate_to_v2(profile)
        elseif profile.version == 2 then migrate_to_v3(profile)
        elseif profile.version == 3 then migrate_to_v4(profile)
        elseif profile.version == 4 then migrate_to_v5(profile)
        elseif profile.version == 5 then migrate_to_v6(profile)
        elseif profile.version == 6 then migrate_to_v7(profile)
        elseif profile.version == 7 then migrate_to_v8(profile)
        elseif profile.version == 8 then migrate_to_v9(profile)
        elseif profile.version == 9 then migrate_to_v10(profile)
        elseif profile.version == 10 then migrate_to_v11(profile)
        elseif profile.version == 11 then migrate_to_v12(profile)
        elseif profile.version == 12 then migrate_to_v13(profile)
        elseif profile.version == 13 then migrate_to_v14(profile)
        elseif profile.version == 14 then migrate_to_v15(profile)
        elseif profile.version == 15 then migrate_to_v16(profile)
        elseif profile.version == 16 then migrate_to_v17(profile)
        elseif profile.version == 17 then migrate_to_v18(profile)
        elseif profile.version == 18 then migrate_to_v19(profile)
        elseif profile.version == 19 then migrate_to_v20(profile)
        elseif profile.version == 20 then migrate_to_v21(profile)
        else error("unsupported save version: " .. tostring(profile.version)) end
        changed = true
    end
    return profile, changed
end
M.CURRENT_VERSION = CURRENT_VERSION
return M
