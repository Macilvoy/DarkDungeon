local classes = require "game.domain.classes"
local M = {}
local function copy(source)
    local result = {}
    for key, value in pairs(source) do result[key] = value end
    return result
end
function M.create(id, name, class_id)
    assert(type(id) == "string" and id ~= "", "character id is required")
    assert(type(name) == "string" and name:match("%S"), "character name is required")
    local class = classes.get(class_id)
    assert(class, "unknown class: " .. tostring(class_id))
    return { id = id, name = name, class_id = class_id, level = 1, experience = 0,
        stats = copy(class.stats), health = class.stats.max_health, status = "available",
        equipment = {}, inventory = {}, history = {} }
end
function M.is_deployable(entry) return entry.status == "available" and entry.health > 0 end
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
