local dungeons = require "game.domain.dungeons"
local profiles = require "game.services.profile"
local town = require "game.services.town"
local town_domain = require "game.domain.town"
local M = {}
function M.start(profile, character_id, dungeon_id, mode)
    local dungeon = assert(dungeons.get(dungeon_id), "unknown dungeon")
    local run_number = profile.next_expedition_id or 1
    local expedition_id = "expedition-" .. tostring(run_number)
    profiles.deploy(profile, character_id, { expedition_id = expedition_id, dungeon_id = dungeon_id })
    profile.next_expedition_id = run_number + 1
    local objectives = {}
    for objective_id in pairs(dungeon.objectives or {}) do objectives[objective_id] = false end
    return { id = expedition_id, character_id = character_id, dungeon_id = dungeon_id,
        mode_id = mode and mode.id or "legacy", finish_type = mode and mode.finish_type or "legacy",
        finish_task_id = mode and mode.task_id or nil, finish_boss_id = mode and mode.boss_id or nil,
        room_id = dungeon.start_room, previous_room_id = nil, depth = 1, visited = { [dungeon.start_room] = true },
        discovered = {}, collected_rooms = {}, interactions = {}, loot = {}, objectives = objectives,
        unlocked_doors = {}, hazards = {}, defeated_enemies = {}, pending_statuses = {}, state = "active" }
end

function M.finish_status(session)
    local finish_type = session.finish_type or "legacy"
    if finish_type == "task" then
        local complete = session.objectives and session.objectives[session.finish_task_id] == true
        return { type = finish_type, ready = complete, requirement = "Complete " .. tostring(session.finish_task_id), reason = complete and "Task complete" or "Mandatory task incomplete" }
    elseif finish_type == "boss" then
        local defeated = false
        for _, room_id in ipairs(session.defeated_enemies and session.defeated_enemies_order or {}) do
            local room = dungeons.get(session.dungeon_id).rooms[room_id]
            if room and room.enemy and room.enemy.id == session.finish_boss_id then defeated = true end
        end
        for room_id in pairs(session.defeated_enemies or {}) do
            local room = dungeons.get(session.dungeon_id).rooms[room_id]
            if room and room.enemy and room.enemy.id == session.finish_boss_id then defeated = true end
        end
        return { type = finish_type, ready = defeated, requirement = "Defeat " .. tostring(session.finish_boss_id), reason = defeated and "Boss defeated" or "Boss remains" }
    end
    return { type = finish_type, ready = true, requirement = "Find the exit", reason = "Exit is open" }
end
function M.move(session, room_id)
    assert(session.state == "active", "expedition is not active")
    local dungeon = dungeons.get(session.dungeon_id)
    local room = dungeon.rooms[session.room_id]
    if room.hazard then
        assert(session.hazards and session.hazards[session.room_id], "must resolve the room hazard before leaving")
    end
    local connected = false
    for _, id in ipairs(room.connections) do if id == room_id then connected = true end end
    assert(connected, "room is not connected")
    local door = room.doors and room.doors[room_id]
    if door and door.locked then assert(session.unlocked_doors and session.unlocked_doors[room_id], "door is locked") end
    session.previous_room_id = session.room_id
    session.room_id = room_id
    session.depth = (session.depth or 1) + 1
    session.visited = session.visited or {}
    session.visited[room_id] = true
    return dungeon.rooms[room_id]
end
function M.open_door(profile, session, destination_room_id)
    assert(session.state == "active", "expedition is not active")
    local dungeon = dungeons.get(session.dungeon_id)
    local room = dungeon.rooms[session.room_id]
    local connected = false
    for _, id in ipairs(room.connections) do if id == destination_room_id then connected = true end end
    assert(connected, "room is not connected")
    local door = room.doors and room.doors[destination_room_id]
    assert(door and door.locked, "there is no locked door to open")
    session.unlocked_doors = session.unlocked_doors or {}
    if session.unlocked_doors[destination_room_id] then return false end
    local key_id = assert(door.key_id, "locked door has no key definition")
    session.loot = session.loot or {}
    local source = session.loot[key_id] and session.loot[key_id] > 0 and "loot" or "inventory"
    local count = source == "loot" and session.loot[key_id] or (profile.inventory[key_id] or 0)
    assert(count > 0, "required key is missing")
    if door.consume_key then
        if source == "loot" then
            if count == 1 then session.loot[key_id] = nil else session.loot[key_id] = count - 1 end
        else
            if count == 1 then profile.inventory[key_id] = nil else profile.inventory[key_id] = count - 1 end
        end
    end
    session.unlocked_doors[destination_room_id] = true
    return true
end
function M.inspect_hazard(session)
    assert(session.state == "active", "expedition is not active")
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    if not room.hazard then return nil end
    return {
        id = room.hazard.id, name = room.hazard.name, warning = room.hazard.warning,
        damage = room.hazard.damage, state = session.hazards and session.hazards[session.room_id] or "armed",
    }
end
function M.resolve_hazard(profile, session, action)
    assert(session.state == "active", "expedition is not active")
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    local hazard = assert(room.hazard, "there is no hazard in this room")
    session.hazards = session.hazards or {}
    if session.hazards[session.room_id] then return nil, session.hazards[session.room_id] end
    if action == "disarm" then
        local count = profile.inventory.disarm_kit or 0
        assert(count > 0, "a disarm kit is required")
        if count == 1 then profile.inventory.disarm_kit = nil
        else profile.inventory.disarm_kit = count - 1 end
        session.hazards[session.room_id] = "disarmed"
    elseif action == "trigger" then
        session.hazards[session.room_id] = "triggered"
    else
        error("unknown hazard action")
    end
    return hazard, session.hazards[session.room_id]
end
function M.discover(session)
    assert(session.state == "active", "expedition is not active")
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    session.discovered = session.discovered or {}
    if session.discovered[session.room_id] then return nil end
    session.discovered[session.room_id] = true
    return room.discovery
end
function M.interact(session, interaction_id)
    assert(session.state == "active", "expedition is not active")
    local dungeon = dungeons.get(session.dungeon_id)
    local room = dungeon.rooms[session.room_id]
    local definition = assert(room.interactions and room.interactions[interaction_id], "interaction is not available in this room")
    session.interactions = session.interactions or {}
    if session.interactions[interaction_id] then return false, definition end
    session.interactions[interaction_id] = true
    for objective_id, objective in pairs(dungeon.objectives or {}) do
        if (objective.type == "interact" or objective.type == "rescue") and objective.room_id == session.room_id and objective.interaction_id == interaction_id then
            M.complete_objective(session, objective_id)
        end
    end
    return true, definition
end
function M.complete_objective(session, objective_id)
    assert(session.state == "active", "expedition is not active")
    local definitions = dungeons.get(session.dungeon_id).objectives or {}
    assert(definitions[objective_id], "unknown expedition objective")
    session.objectives = session.objectives or {}
    if session.objectives[objective_id] then return false end
    session.objectives[objective_id] = true
    return true
end
function M.collect_room_loot(session)
    assert(session.state == "active", "expedition is not active")
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    if room.hazard then assert(session.hazards and session.hazards[session.room_id], "must resolve the room hazard before looting") end
    session.collected_rooms = session.collected_rooms or {}
    session.loot = session.loot or {}
    if not room.loot or session.collected_rooms[session.room_id] then return false end
    for item, amount in pairs(room.loot) do session.loot[item] = (session.loot[item] or 0) + amount end
    local rare = town_domain.rare_loot(session.town_rank or "F", session.expedition_number or 1, session.depth or 1)
    if rare then session.loot[rare] = (session.loot[rare] or 0) + 1 end
    session.collected_rooms[session.room_id] = true
    for objective_id, definition in pairs(dungeons.get(session.dungeon_id).objectives or {}) do
        if definition.type == "collect_item" and not session.objectives[objective_id] then
            local required = definition.count or 1
            if (session.loot[definition.item_id] or 0) >= required then
                M.complete_objective(session, objective_id)
            end
        end
    end
    return true
end
local function finish(profile, session, operation_id, outcome, cause)
    assert(type(operation_id) == "string" and operation_id ~= "", "operation id required")
    assert(session.state == "active", "expedition is not active")
    assert(not profile.expedition_results[operation_id], "outcome already committed")
    session.loot = session.loot or {}
    local objective_results, gold_reward = {}, 0
    local definitions = dungeons.get(session.dungeon_id).objectives or {}
    for objective_id, definition in pairs(definitions) do
        local completed = session.objectives and session.objectives[objective_id] == true or false
        objective_results[objective_id] = completed
        if completed and outcome == "extracted" and definition.reward then gold_reward = gold_reward + (definition.reward.gold or 0) end
    end
    if gold_reward > 0 then profile.gold = (profile.gold or 0) + gold_reward end
    local new_town_rank = town.apply_expedition_depth(profile, session.depth or 1, outcome == "extracted")
    local returned_character = profiles.return_from_expedition(profile, session.character_id, outcome, {
        expedition_id = session.id, dungeon_id = session.dungeon_id, objectives = objective_results,
        gold_reward = gold_reward, cause = cause, room_id = session.room_id,
        enemy_id = session.combat and session.combat.enemy and session.combat.enemy.id or nil,
        experience_awarded = session.experience_awarded or 0,
    })
    if outcome == "extracted" or outcome == "retreated" then
        for item, amount in pairs(session.loot) do profiles.add_item(profile, item, amount) end
    end
    local result = { operation_id = operation_id, expedition_id = session.id, dungeon_id = session.dungeon_id,
        character_id = session.character_id, outcome = outcome, cause = cause,
        loot = session.loot, objectives = objective_results, gold_reward = gold_reward,
        injuries = returned_character.injuries, experience_awarded = session.experience_awarded or 0,
        deepest_depth = profile.deepest_depth, town_rank = profile.town_rank, rank_changed = new_town_rank }
    profile.expedition_results[operation_id] = result
    session.state = "resolved"
    return result
end
function M.extract(profile, session, operation_id)
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    assert(room.exit, "must reach an exit room to extract")
    local exit_status = M.finish_status(session)
    assert(exit_status.ready, exit_status.reason)
    return finish(profile, session, operation_id, "extracted")
end
function M.retreat(profile, session, operation_id)
    return finish(profile, session, operation_id, "retreated")
end
function M.character_died(profile, session, operation_id, cause)
    return finish(profile, session, operation_id, "dead", cause)
end
return M
