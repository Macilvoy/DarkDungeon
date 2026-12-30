local combat = require "game.domain.combat"
local classes = require "game.domain.classes"
local dungeons = require "game.domain.dungeons"
local expedition = require "game.services.expedition"
local items = require "game.domain.items"
local characters = require "game.domain.character"
local skills = require "game.domain.skills"
local M = {}
local function character_for(profile, id)
    for _, entry in ipairs(profile.roster) do if entry.id == id then return entry end end
    error("character not found")
end
local function equipment_bonus(character, field)
    local total = 0
    for slot, item_id in pairs(character.equipment or {}) do
        local definition = items.get(item_id)
        if definition then
            total = total + (definition[field] or 0)
            local upgrade_field = (slot == "weapon" and field == "power") or (slot == "armor" and field == "defense")
            if upgrade_field then total = total + ((character.gear_upgrades or {})[slot] or 0) end
        end
    end
    total = total + skills.bonus(character, field)
    return total
end
function M.start(profile, character_id, dungeon_id, mode)
    local session = expedition.start(profile, character_id, dungeon_id, mode)
    session.combat, session.encounter_wins, session.experience_awarded = nil, 0, 0
    session.town_rank = profile.town_rank or "F"
    session.expedition_number = tonumber((session.id or ""):match("(%d+)$")) or 1
    return session
end
function M.finish_status(session) return expedition.finish_status(session) end
function M.move(session, room_id)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "must resolve the current encounter first") end
    local room = expedition.move(session, room_id)
    session.defeated_enemies = session.defeated_enemies or {}
    if room.enemy and not session.defeated_enemies[room_id] then
        local scaled = {}
        for key, value in pairs(room.enemy) do scaled[key] = value end
        local challenge = require("game.domain.town").challenge(session.town_rank or "F")
        scaled.health = scaled.health + challenge.health
        scaled.power = scaled.power + challenge.power
        scaled.defense = scaled.defense + challenge.defense
        session.combat = combat.new(scaled)
    else session.combat = nil end
    if session.combat and session.pending_statuses then
        for status_id, effect in pairs(session.pending_statuses) do session.combat.statuses[status_id] = effect end
        session.pending_statuses = {}
    end
    return room, session.combat
end
function M.discover(session)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "must resolve the current encounter before exploring") end
    local discovery = expedition.discover(session)
    if discovery then
        local definitions = dungeons.get(session.dungeon_id).objectives or {}
        for objective_id, definition in pairs(definitions) do
            if definition.type == "discover_room" and definition.room_id == session.room_id then
                expedition.complete_objective(session, objective_id)
            end
        end
    end
    return discovery
end
local function apply_player_turn_status(profile, session)
    local encounter = session.combat
    local character = character_for(profile, session.character_id)
    local _, lethal_status = combat.tick_statuses(encounter, character)
    if character.health == 0 then
        session.death_result = expedition.character_died(profile, session, "status-" .. session.id, "Died from " .. tostring(lethal_status or "status"))
        return false
    end
    return true
end
function M.interact(session, interaction_id)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "must resolve the current encounter before interacting") end
    return expedition.interact(session, interaction_id)
end
local function record_victory(session, encounter, character)
    if encounter.state == "won" then
        session.defeated_enemies = session.defeated_enemies or {}
        session.defeated_enemies[session.room_id] = true
        session.encounter_wins = session.encounter_wins + 1
        local objective_definitions = dungeons.get(session.dungeon_id).objectives or {}
        for objective_id, definition in pairs(objective_definitions) do
            if definition.type == "defeat_enemy" and definition.enemy_id == encounter.enemy.id then
                expedition.complete_objective(session, objective_id)
            end
        end
        session.experience_awarded = session.experience_awarded + 25
    end
end
function M.player_attack(profile, session)
    assert(session.state == "active", "expedition is not active")
    local encounter = assert(session.combat, "there is no active encounter")
    assert(encounter.state == "player_turn", "not the player's turn")
    local character = character_for(profile, session.character_id)
    local can_act = apply_player_turn_status(profile, session)
    if not can_act then return 0, encounter.state, session.death_result end
    local damage = combat.player_attack(encounter, character, equipment_bonus(character, "power"))
    record_victory(session, encounter, character)
    return damage, encounter.state
end
function M.use_ability(profile, session)
    assert(session.state == "active", "expedition is not active")
    local encounter = assert(session.combat, "there is no active encounter")
    assert(encounter.state == "player_turn", "not the player's turn")
    local character = character_for(profile, session.character_id)
    local can_act = apply_player_turn_status(profile, session)
    if not can_act then return 0, encounter.state, session.death_result end
    local ability = assert(classes.get_ability(character.class_id), "class ability is not defined")
    local amount, state, result = combat.use_ability(encounter, character, ability, equipment_bonus(character, "power"))
    record_victory(session, encounter, character)
    return amount, state, result
end
function M.enemy_attack(profile, session)
    assert(session.state == "active", "expedition is not active")
    local encounter = assert(session.combat, "there is no active encounter")
    local character = character_for(profile, session.character_id)
    local damage, state, intent = combat.enemy_attack(encounter, character, equipment_bonus(character, "defense"))
    characters.add_stress(character, 6)
    if encounter.state == "player_down" then
        session.death_result = expedition.character_died(profile, session, "death-" .. session.id, "Killed by " .. encounter.enemy.name)
    end
    return damage, encounter.state, session.death_result, intent
end
function M.defend(profile, session)
    assert(session.state == "active", "expedition is not active")
    local encounter = assert(session.combat, "there is no active encounter")
    assert(encounter.state == "player_turn", "not the player's turn")
    local can_act = apply_player_turn_status(profile, session)
    if not can_act then return false, encounter.state, session.death_result end
    return combat.defend(encounter), encounter.state, nil
end
function M.use_bandage(profile, session)
    assert(session.state == "active", "expedition is not active")
    local character = character_for(profile, session.character_id)
    assert(character.health > 0, "a dead character cannot use items")
    local definition = assert(items.get("bandage"), "bandage definition missing")
    if session.combat then assert(session.combat.state == "player_turn", "cannot use a consumable outside the player's turn") end
    local count = profile.inventory.bandage or 0
    assert(count > 0, "no bandages available")
    assert(character.health < character.stats.max_health, "character is already at full health")
    local healed = math.min(definition.healing, character.stats.max_health - character.health)
    profile.inventory.bandage = count - 1
    character.health = character.health + healed
    if session.combat then
        combat.clear_status(session.combat, "bleeding")
        session.combat.state = "enemy_turn"
    end
    return healed
end
function M.use_antidote(profile, session)
    assert(session.state == "active", "expedition is not active")
    local character = character_for(profile, session.character_id)
    assert(character.health > 0, "a dead character cannot use items")
    local encounter = assert(session.combat, "antidotes can only be used during combat")
    assert(encounter.state == "player_turn", "cannot use a consumable outside the player's turn")
    assert(encounter.statuses and encounter.statuses.poison, "character is not poisoned")
    local count = profile.inventory.antidote or 0
    assert(count > 0, "no antidotes available")
    if count == 1 then profile.inventory.antidote = nil else profile.inventory.antidote = count - 1 end
    combat.clear_status(encounter, "poison")
    encounter.state = "enemy_turn"
    return true
end
function M.open_door(profile, session, destination_room_id)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "must resolve the current encounter before opening doors") end
    return expedition.open_door(profile, session, destination_room_id)
end
function M.inspect_hazard(session)
    return expedition.inspect_hazard(session)
end
function M.resolve_hazard(profile, session, action)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "must resolve the current encounter before handling hazards") end
    local hazard, state = expedition.resolve_hazard(profile, session, action)
    if not hazard then return { status = state or "resolved", damage = 0 } end
    if action == "disarm" then return { status = "disarmed", damage = 0 } end
    local character = character_for(profile, session.character_id)
    if hazard.status then
        session.pending_statuses = session.pending_statuses or {}
        session.pending_statuses[hazard.status.id] = { damage = hazard.status.damage, turns = hazard.status.turns }
    end
    local damage = characters.apply_environmental_damage(character, hazard.damage)
    if hazard.injury then characters.add_injury(character, hazard.injury) end
    local death_result
    if character.health == 0 then
        death_result = expedition.character_died(profile, session, "hazard-" .. session.id, "Killed by " .. hazard.name)
    end
    return { status = death_result and "dead" or "triggered", damage = damage, pending_status = hazard.status and hazard.status.id or nil, death_result = death_result }
end
function M.collect_room_loot(session)
    assert(session.state == "active", "expedition is not active")
    if session.combat then assert(session.combat.state == "won", "cannot loot before defeating the room enemy") end
    return expedition.collect_room_loot(session)
end
function M.extract(profile, session, operation_id)
    if session.combat then assert(session.combat.state == "won", "cannot extract during an unresolved encounter") end
    return expedition.extract(profile, session, operation_id)
end
function M.retreat(profile, session, operation_id)
    if session.combat then assert(session.combat.state == "won", "cannot retreat during an unresolved encounter") end
    return expedition.retreat(profile, session, operation_id)
end
function M.current_room(session) return dungeons.get(session.dungeon_id).rooms[session.room_id] end
return M
