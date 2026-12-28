local M = {}
function M.new(enemy)
    assert(type(enemy) == "table" and enemy.health > 0, "living enemy required")
    return { enemy = { id = enemy.id, name = enemy.name, health = enemy.health, power = enemy.power, defense = enemy.defense or 0 },
        state = "player_turn", rounds = 0, log = {} }
end
function M.player_attack(encounter, character, weapon_bonus)
    assert(encounter.state == "player_turn", "not the player's turn")
    assert(encounter.enemy.health > 0, "enemy is already defeated")
    local damage = math.max(1, character.stats.power + (weapon_bonus or 0) - encounter.enemy.defense)
    encounter.enemy.health = math.max(0, encounter.enemy.health - damage)
    table.insert(encounter.log, { actor = "player", action = "attack", damage = damage })
    if encounter.enemy.health == 0 then encounter.state = "won" else encounter.state = "enemy_turn" end
    return damage
end
function M.enemy_attack(encounter, character, armor_bonus)
    assert(encounter.state == "enemy_turn", "not the enemy's turn")
    local damage = math.max(0, encounter.enemy.power - character.stats.defense - (armor_bonus or 0))
    character.health = math.max(0, character.health - damage)
    if character.health == 0 then character.condition = "critical" end
    encounter.rounds = encounter.rounds + 1
    table.insert(encounter.log, { actor = "enemy", action = "attack", damage = damage })
    encounter.state = character.health == 0 and "player_down" or "player_turn"
    return damage
end
return M
