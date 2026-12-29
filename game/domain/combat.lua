local M = {}
local INTENT_MULTIPLIER = { strike = 1, heavy_strike = 1.5, aimed_shot = 1.5, poison_shot = 1.25, sapping_blow = 1.25 }
local function copy_sequence(sequence)
    if type(sequence) ~= "table" then return nil end
    local result = {}
    for index, value in ipairs(sequence) do result[index] = value end
    return result
end
local function advance_intent(encounter)
    local sequence = encounter.enemy.intent_sequence
    if sequence and #sequence > 0 then encounter.enemy.intent = sequence[(encounter.enemy_turns % #sequence) + 1] end
end
function M.new(enemy)
    assert(type(enemy) == "table" and enemy.health > 0, "living enemy required")
    local sequence = copy_sequence(enemy.intent_sequence)
    local enemy_state = {
        id = enemy.id, name = enemy.name, health = enemy.health, power = enemy.power,
        defense = enemy.defense or 0, intent_sequence = sequence,
        intent = sequence and sequence[1] or enemy.intent or "strike",
    }
    return { enemy = enemy_state, state = "player_turn", rounds = 0, enemy_turns = 0,
        guarding = false, statuses = {}, abilities_used = {}, log = {} }
end
function M.player_attack(encounter, character, weapon_bonus)
    assert(encounter.state == "player_turn", "not the player's turn")
    assert(encounter.enemy.health > 0, "enemy is already defeated")
    local raw_damage = math.max(1, character.stats.power - (encounter.action_power_penalty or 0) + (weapon_bonus or 0) - encounter.enemy.defense)
    encounter.action_power_penalty = nil
    local enemy_braced = encounter.enemy.braced == true
    local damage = enemy_braced and math.max(1, math.ceil(raw_damage / 2)) or raw_damage
    encounter.enemy.braced = false
    encounter.enemy.health = math.max(0, encounter.enemy.health - damage)
    encounter.log = encounter.log or {}
    table.insert(encounter.log, { actor = "player", action = "attack", damage = damage, enemy_braced = enemy_braced })
    if encounter.enemy.health == 0 then encounter.state = "won" else encounter.state = "enemy_turn" end
    return damage
end
function M.use_ability(encounter, character, ability, weapon_bonus)
    assert(encounter.state == "player_turn", "not the player's turn")
    assert(encounter.enemy.health > 0, "enemy is already defeated")
    assert(type(ability) == "table" and type(ability.id) == "string", "ability definition is required")
    encounter.abilities_used = encounter.abilities_used or {}
    assert(not encounter.abilities_used[ability.id], "ability has already been used in this encounter")
    encounter.log = encounter.log or {}
    local result = { ability_id = ability.id, effect = ability.effect }
    if ability.effect == "mend" then
        local can_heal = character.health < character.stats.max_health
        local can_cleanse = false
        for _, status_id in ipairs(ability.cleanses or {}) do
            if encounter.statuses and encounter.statuses[status_id] then can_cleanse = true end
        end
        assert(can_heal or can_cleanse or ability.ward_if_full, "there is nothing to restore")
        local before = character.health
        character.health = math.min(character.stats.max_health, character.health + (ability.healing or 0))
        result.healing = character.health - before
        result.cleansed = {}
        for _, status_id in ipairs(ability.cleanses or {}) do
            if M.clear_status(encounter, status_id) then table.insert(result.cleansed, status_id) end
        end
        if result.healing == 0 and #result.cleansed == 0 then
            encounter.guarding = true
            result.warded = true
        end
        encounter.action_power_penalty = nil
        encounter.state = "enemy_turn"
        table.insert(encounter.log, { actor = "player", action = "ability", ability = ability.id, healing = result.healing, cleansed = result.cleansed, warded = result.warded == true })
        encounter.abilities_used[ability.id] = true
        return result.healing, encounter.state, result
    end
    assert(ability.effect == "guarded_strike" or ability.effect == "piercing_strike", "unsupported ability effect")
    local raw_damage = math.max(1, character.stats.power - (encounter.action_power_penalty or 0) + (weapon_bonus or 0) + (ability.bonus_damage or 0) - encounter.enemy.defense)
    encounter.action_power_penalty = nil
    local enemy_braced = encounter.enemy.braced == true
    local damage = raw_damage
    if enemy_braced and ability.effect ~= "piercing_strike" then damage = math.max(1, math.ceil(raw_damage / 2)) end
    encounter.enemy.braced = false
    encounter.enemy.health = math.max(0, encounter.enemy.health - damage)
    result.damage = damage
    result.ignored_brace = enemy_braced and ability.effect == "piercing_strike"
    if ability.effect == "guarded_strike" and encounter.enemy.health > 0 then
        encounter.guarding = true
        result.guarding = true
    end
    encounter.state = encounter.enemy.health == 0 and "won" or "enemy_turn"
    encounter.abilities_used[ability.id] = true
    table.insert(encounter.log, { actor = "player", action = "ability", ability = ability.id, damage = damage, enemy_braced = enemy_braced, ignored_brace = result.ignored_brace })
    return damage, encounter.state, result
end
function M.defend(encounter)
    assert(encounter.state == "player_turn", "not the player's turn")
    encounter.guarding = true
    encounter.action_power_penalty = nil
    encounter.state = "enemy_turn"
    encounter.log = encounter.log or {}
    table.insert(encounter.log, { actor = "player", action = "defend" })
    return true
end
function M.enemy_attack(encounter, character, armor_bonus)
    assert(encounter.state == "enemy_turn", "not the enemy's turn")
    local intent = encounter.enemy.intent or "strike"
    encounter.rounds = (encounter.rounds or 0) + 1
    encounter.enemy_turns = (encounter.enemy_turns or 0) + 1
    encounter.log = encounter.log or {}
    if intent == "brace" then
        encounter.enemy.braced = true
        table.insert(encounter.log, { actor = "enemy", action = "brace", intent = intent, damage = 0 })
        advance_intent(encounter)
        encounter.state = "player_turn"
        return 0, encounter.state, intent
    end
    local multiplier = INTENT_MULTIPLIER[intent] or 1
    local raw_damage = math.ceil(encounter.enemy.power * multiplier)
    local damage = math.max(0, raw_damage - character.stats.defense - (armor_bonus or 0))
    local guarded = encounter.guarding == true
    if guarded then damage = math.ceil(damage / 2); encounter.guarding = false end
    character.health = math.max(0, character.health - damage)
    if character.health == 0 then character.condition = "critical" end
    table.insert(encounter.log, { actor = "enemy", action = "attack", intent = intent, guarded = guarded, damage = damage })
    encounter.statuses = encounter.statuses or {}
    if intent == "aimed_shot" and not guarded and damage > 0 and character.health > 0 then
        encounter.statuses.bleeding = { damage = 1, turns = 2 }
    elseif intent == "poison_shot" and not guarded and damage > 0 and character.health > 0 then
        encounter.statuses.poison = { damage = 1, turns = 3 }
    elseif intent == "sapping_blow" and not guarded and damage > 0 and character.health > 0 then
        encounter.statuses.weakened = { power_penalty = 2, turns = 2 }
    end
    advance_intent(encounter)
    encounter.state = character.health == 0 and "player_down" or "player_turn"
    return damage, encounter.state, intent
end
function M.tick_statuses(encounter, character)
    encounter.statuses = encounter.statuses or {}
    local total_damage, lethal_status = 0, nil
    for _, status_id in ipairs({ "bleeding", "poison" }) do
        local effect = encounter.statuses[status_id]
        if effect then
            local damage = math.min(character.health, effect.damage or 1)
            character.health = math.max(0, character.health - damage)
            total_damage = total_damage + damage
            effect.turns = (effect.turns or 1) - 1
            if effect.turns <= 0 then encounter.statuses[status_id] = nil end
            encounter.log = encounter.log or {}
            table.insert(encounter.log, { actor = "status", effect = status_id, damage = damage, remaining = effect.turns })
            if character.health == 0 then
                character.condition = "critical"
                encounter.state = "player_down"
                lethal_status = status_id
                break
            end
        end
    end
    encounter.action_power_penalty = 0
    local weakened = encounter.statuses.weakened
    if weakened then
        encounter.action_power_penalty = weakened.power_penalty or 2
        weakened.turns = (weakened.turns or 1) - 1
        if weakened.turns <= 0 then encounter.statuses.weakened = nil end
        encounter.log = encounter.log or {}
        table.insert(encounter.log, { actor = "status", effect = "weakened", power_penalty = encounter.action_power_penalty, remaining = weakened.turns })
    end
    return total_damage, lethal_status
end
function M.clear_status(encounter, status_id)
    if not encounter then return false end
    encounter.statuses = encounter.statuses or {}
    local existed = encounter.statuses[status_id] ~= nil
    encounter.statuses[status_id] = nil
    if status_id == "weakened" then encounter.action_power_penalty = 0 end
    return existed
end
return M
