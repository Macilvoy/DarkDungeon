package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local saves = require "game.services.save_service"
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end
local function adapter_for(primary, backup)
    local adapter = { primary = copy(primary), backup = copy(backup) }
    function adapter.load(key) return copy(adapter.primary) end
    function adapter.save(key, value) adapter.primary = copy(value); return true end
    function adapter.load_backup(key) return copy(adapter.backup) end
    function adapter.save_backup(key, value) adapter.backup = copy(value); return true end
    return adapter
end
test("version one profiles migrate and persist as version eight", function()
    local old = profiles.new()
    old.version = 1
    old.next_expedition_id = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8 and loaded.next_expedition_id == 1)
    assert(adapter.primary.version == 8)
    assert(adapter.backup.version == 1)
end)
test("version two active expeditions migrate their objective progress", function()
    local old = profiles.new()
    old.version = 2
    local hero = profiles.recruit(old, "Vera", "knight")
    hero.status = "deployed"
    old.active_expedition = {
        id = "expedition-7", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "sanctum", state = "active", encounter_wins = 1
    }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8)
    assert(loaded.active_expedition.objectives.silence_grave_watcher == true)
    assert(adapter.primary.version == 8 and adapter.backup.version == 2)
end)
test("version three active expeditions migrate and preserve an unlocked door", function()
    local old = profiles.new()
    old.version = 3
    local hero = profiles.recruit(old, "Lena", "rogue")
    hero.status = "deployed"
    old.active_expedition = {
        id = "expedition-8", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "sanctum", state = "active",
        objectives = { silence_grave_watcher = true },
        visited = { entrance = true, crypt = true, sanctum = true }
    }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8)
    assert(loaded.active_expedition.unlocked_doors.sanctum == true)
    assert(adapter.primary.version == 8 and adapter.backup.version == 3)
end)
test("version four profiles migrate recruitment state", function()
    local old = profiles.new()
    old.version = 4
    old.recruitment_cycle = nil
    old.recruitment_candidates = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8 and loaded.recruitment_cycle == 0)
    assert(type(loaded.recruitment_candidates) == "table" and #loaded.recruitment_candidates == 0)
    assert(adapter.primary.version == 8 and adapter.backup.version == 4)
end)
test("version five profiles migrate character and memorial history", function()
    local old = profiles.new()
    old.version = 5
    local hero = profiles.recruit(old, "Dain", "knight")
    hero.history = nil
    old.memorial = { { id = "legacy-dead", name = "Old Mara", class_id = "rogue", level = 3 } }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8)
    assert(type(loaded.roster[1].history) == "table" and #loaded.roster[1].history == 0)
    assert(type(loaded.memorial[1].history) == "table" and loaded.memorial[1].cause == "Unknown")
    assert(adapter.primary.version == 8 and adapter.backup.version == 5)
end)
test("version six active expeditions migrate hazard state safely", function()
    local old = profiles.new()
    old.version = 6
    local hero = profiles.recruit(old, "Sera", "rogue")
    hero.status = "deployed"
    old.active_expedition = {
        id = "expedition-12", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "ossuary", state = "active",
        objectives = { silence_grave_watcher = false },
        unlocked_doors = {}, visited = { entrance = true, ossuary = true }
    }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8)
    assert(loaded.active_expedition.hazards.ossuary == "disarmed")
    assert(adapter.primary.version == 8 and adapter.backup.version == 6)
end)
test("version seven active expeditions migrate discovery objective progress", function()
    local old = profiles.new()
    old.version = 7
    local hero = profiles.recruit(old, "Nera", "cleric")
    hero.status = "deployed"
    old.active_expedition = {
        id = "expedition-13", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "ossuary", state = "active",
        objectives = { silence_grave_watcher = false, recover_iron_sword = false },
        discovered = { ossuary = true }, unlocked_doors = {},
        hazards = { ossuary = "disarmed" }, visited = { entrance = true, ossuary = true },
        collected_rooms = {}, loot = {}
    }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8)
    assert(loaded.active_expedition.objectives.discover_ossuary == true)
    assert(adapter.primary.version == 8 and adapter.backup.version == 7)
end)
test("version eight profiles migrate persistent character conditions", function()
    local old = profiles.new()
    old.version = 8
    local hero = profiles.recruit(old, "Ilya", "knight")
    hero.status_effects = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 9)
    assert(type(loaded.roster[1].status_effects) == "table")
    assert(#loaded.roster[1].status_effects == 0)
    assert(adapter.primary.version == 9 and adapter.backup.version == 8)
end)
test("persistent status effects survive a save and load round trip", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Ilya", "knight")
    require("game.domain.character").add_status_effect(hero, "bleeding", 2, 2)
    local adapter = adapter_for(profile, nil)
    assert(saves.save(adapter, profile))
    local loaded = saves.load(adapter)
    local effect = loaded.roster[1].status_effects[1]
    assert(effect.id == "bleeding" and effect.damage == 2 and effect.ticks_remaining == 2)
end)
test("corrupt primary profile recovers from a valid backup", function()
    local backup = profiles.new()
    backup.version = 1
    backup.next_expedition_id = nil
    local adapter = adapter_for({ version = 99 }, backup)
    local loaded = saves.load(adapter)
    assert(loaded.version == 8 and loaded.next_expedition_id == 1)
    assert(adapter.primary.version == 8)
    assert(adapter.backup.version == 1)
end)
test("missing primary and backup create a new profile", function()
    local adapter = adapter_for(nil, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == profiles.SAVE_VERSION and #loaded.roster == 0)
end)
test("two invalid save copies produce an explicit recovery error", function()
    local adapter = adapter_for({ version = 99 }, { version = 88 })
    assert(not pcall(saves.load, adapter))
end)
test("save snapshots the previous valid profile before replacement", function()
    local old = profiles.new()
    local adapter = adapter_for(old, nil)
    local updated = copy(old)
    updated.gold = 250
    assert(saves.save(adapter, updated))
    assert(adapter.primary.gold == 250)
    assert(adapter.backup.gold == 100)
end)
test("backup write failure prevents replacing the primary save", function()
    local old = profiles.new()
    local adapter = adapter_for(old, nil)
    adapter.save_backup = function() return false end
    local updated = copy(old)
    updated.gold = 999
    assert(saves.save(adapter, updated) == false)
    assert(adapter.primary.gold == 100)
end)
print("All save migration and recovery tests passed.")
