local classes = require "game.domain.classes"
local traits = require "game.domain.traits"
local quirks = require "game.domain.quirks"
local M = {}
M.INJURIES = {
    wounded = { name = "Wounded", stat_modifiers = { max_health = -4 }, recovery_cost = 30, permanent = false, kind = "injury" },
    infection = { name = "Infection", stat_modifiers = { defense = -1 }, recovery_cost = 25, permanent = false, kind = "disease" },
    lost_arm = { name = "Lost Arm", stat_modifiers = { power = -2 }, permanent = true, kind = "limb" },
    lost_leg = { name = "Lost Leg", stat_modifiers = { speed = -2 }, permanent = true, kind = "limb" },
}
local function copy(source)
    local result = {}
    for key, value in pairs(source) do result[key] = value end
    return result
end
function M.create(id, name, class_id, trait_id, quirk_id)
    assert(type(id) == "string" and id ~= "", "character id is required")
    assert(type(name) == "string" and name:match("%S"), "character name is required")
    local class = classes.get(class_id)
    assert(class, "unknown class: " .. tostring(class_id))
    trait_id = trait_id or "unremarkable"
    local trait = assert(traits.get(trait_id), "unknown trait: " .. tostring(trait_id))
    quirk_id = quirk_id or "homesick"
    assert(quirks.get(quirk_id), "unknown quirk: " .. tostring(quirk_id))
    local stats = copy(class.stats)
    for stat, modifier in pairs(trait.modifiers or {}) do stats[stat] = stats[stat] + modifier end
    return { id = id, name = name, class_id = class_id, trait_id = trait_id, quirk_id = quirk_id,
        level = 1, experience = 0, banked_experience = 0, stress = 0, skills = {}, gear_upgrades = {},
        stats = stats, health = stats.max_health, status = "available",
        equipment = {}, inventory = {}, injuries = {}, history = {} }
end
function M.trait_definition(trait_id) return traits.get(trait_id) end
function M.injury_definition(injury_id) return M.INJURIES[injury_id] end
function M.has_injury(entry, injury_id)
    for _, existing in ipairs(entry.injuries or {}) do if existing == injury_id then return true end end
    return false
end
function M.add_injury(entry, injury_id)
    local definition = assert(M.injury_definition(injury_id), "unknown injury")
    entry.injuries = entry.injuries or {}
    if M.has_injury(entry, injury_id) then return false end
    table.insert(entry.injuries, injury_id)
    for stat, modifier in pairs(definition.stat_modifiers or {}) do entry.stats[stat] = entry.stats[stat] + modifier end
    if entry.stats.max_health then entry.health = math.min(entry.health, entry.stats.max_health) end
    entry.history = entry.history or {}
    table.insert(entry.history, { type = "injury", injury_id = injury_id })
    return true
end
function M.treat_injury(entry, injury_id)
    local definition = assert(M.injury_definition(injury_id), "unknown injury")
    assert(not definition.permanent, "permanent limb injuries cannot be treated")
    local index
    for i, existing in ipairs(entry.injuries or {}) do if existing == injury_id then index = i; break end end
    assert(index, "character does not have this injury")
    for stat, modifier in pairs(definition.stat_modifiers or {}) do entry.stats[stat] = entry.stats[stat] - modifier end
    table.remove(entry.injuries, index)
    entry.history = entry.history or {}
    table.insert(entry.history, { type = "injury_treated", injury_id = injury_id })
    return definition.recovery_cost
end
function M.is_deployable(entry) return entry.status == "available" and entry.health > 0 end
function M.add_stress(entry, amount)
    assert(type(amount) == "number" and amount >= 0, "stress must be non-negative")
    entry.stress = math.min(100, math.max(0, (entry.stress or 0) + amount))
    return entry.stress
end
function M.relieve_stress(entry, amount)
    assert(type(amount) == "number" and amount >= 0, "stress relief must be non-negative")
    local removed = math.min(entry.stress or 0, amount)
    entry.stress = (entry.stress or 0) - removed
    return removed
end
function M.add_experience_to_bank(entry, amount)
    assert(type(amount) == "number" and amount >= 0 and amount == math.floor(amount), "banked experience must be a non-negative integer")
    entry.banked_experience = (entry.banked_experience or 0) + amount
    return entry.banked_experience
end
function M.add_experience(entry, amount)
    assert(type(amount) == "number" and amount >= 0, "experience must be non-negative")
    entry.experience = entry.experience + amount
    while entry.experience >= entry.level * 100 do
        entry.experience = entry.experience - entry.level * 100
        entry.level = entry.level + 1
        entry.history = entry.history or {}
        table.insert(entry.history, { type = "level_up", level = entry.level })
        entry.stats.max_health = entry.stats.max_health + 2
        entry.stats.power = entry.stats.power + 1
        entry.health = math.min(entry.stats.max_health, entry.health + 2)
    end
end
function M.experience_to_next_level(entry)
    return (entry.level or 1) * 100 - (entry.experience or 0)
end
function M.apply_damage(entry, amount)
    assert(type(amount) == "number" and amount >= 0, "damage must be non-negative")
    local dealt = math.max(0, amount - entry.stats.defense)
    entry.health = math.max(0, entry.health - dealt)
    if entry.health == 0 then entry.condition = "critical" end
    return dealt
end
function M.apply_environmental_damage(entry, amount)
    assert(type(amount) == "number" and amount >= 0, "environmental damage must be non-negative")
    local dealt = math.min(entry.health, amount)
    entry.health = math.max(0, entry.health - dealt)
    if entry.health == 0 then entry.condition = "critical" end
    return dealt
end
return M
