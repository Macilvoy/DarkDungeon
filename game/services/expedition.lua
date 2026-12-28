local dungeons = require "game.domain.dungeons"
local profiles = require "game.services.profile"
local M = {}
function M.start(profile, character_id, dungeon_id)
    local dungeon = assert(dungeons.get(dungeon_id), "unknown dungeon")
    profiles.deploy(profile, character_id)
    local run_number = profile.next_expedition_id or 1
    profile.next_expedition_id = run_number + 1
    local objectives = {}
    for objective_id in pairs(dungeon.objectives or {}) do objectives[objective_id] = false end
    return { id = "expedition-" .. tostring(run_number),
        character_id = character_id, dungeon_id = dungeon_id, room_id = dungeon.start_room,
        visited = { [dungeon.start_room] = true }, discovered = {}, collected_rooms = {}, loot = {},
        objectives = objectives, state = "active" }
end
function M.move(session, room_id)
    assert(session.state == "active", "expedition is not active")
    local dungeon = dungeons.get(session.dungeon_id)
    local room = dungeon.rooms[session.room_id]
    local connected = false
    for _, id in ipairs(room.connections) do if id == room_id then connected = true end end
    assert(connected, "room is not connected")
    session.room_id = room_id
    session.visited[room_id] = true
    return dungeon.rooms[room_id]
end
function M.discover(session)
    assert(session.state == "active", "expedition is not active")
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    if session.discovered[session.room_id] then return nil end
    session.discovered[session.room_id] = true
    return room.discovery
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
    if not room.loot or session.collected_rooms[session.room_id] then return false end
    for item, amount in pairs(room.loot) do session.loot[item] = (session.loot[item] or 0) + amount end
    session.collected_rooms[session.room_id] = true
    return true
end
local function finish(profile, session, operation_id, outcome)
    assert(type(operation_id) == "string" and operation_id ~= "", "operation id required")
    assert(session.state == "active", "expedition is not active")
    assert(not profile.expedition_results[operation_id], "outcome already committed")
    profiles.return_from_expedition(profile, session.character_id, outcome)
    if outcome == "extracted" or outcome == "retreated" then
        for item, amount in pairs(session.loot) do profiles.add_item(profile, item, amount) end
    end
    local objective_results, gold_reward = {}, 0
    local definitions = dungeons.get(session.dungeon_id).objectives or {}
    for objective_id, definition in pairs(definitions) do
        local completed = session.objectives and session.objectives[objective_id] == true or false
        objective_results[objective_id] = completed
        if completed and outcome == "extracted" and definition.reward then
            gold_reward = gold_reward + (definition.reward.gold or 0)
        end
    end
    if gold_reward > 0 then profile.gold = (profile.gold or 0) + gold_reward end
    local result = { operation_id = operation_id, character_id = session.character_id, outcome = outcome,
        loot = session.loot, objectives = objective_results, gold_reward = gold_reward }
    profile.expedition_results[operation_id] = result
    session.state = "resolved"
    return result
end
function M.extract(profile, session, operation_id)
    local room = dungeons.get(session.dungeon_id).rooms[session.room_id]
    assert(room.exit, "must reach an exit room to extract")
    return finish(profile, session, operation_id, "extracted")
end
function M.retreat(profile, session, operation_id)
    return finish(profile, session, operation_id, "retreated")
end
function M.character_died(profile, session, operation_id)
    return finish(profile, session, operation_id, "dead")
end
return M
