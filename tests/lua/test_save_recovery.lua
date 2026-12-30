package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local saves = require "game.services.save_service"
local save_migrations = require "game.services.save_migrations"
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
test("version one profiles migrate and persist as version eleven", function()
    local old = profiles.new()
    old.version = 1
    old.next_expedition_id = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.next_expedition_id == 1)
    assert(adapter.primary.version == 21)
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
    assert(loaded.version == 21)
    assert(loaded.active_expedition.objectives.silence_grave_watcher == true)
    assert(adapter.primary.version == 21 and adapter.backup.version == 2)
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
    assert(loaded.version == 21)
    assert(loaded.active_expedition.unlocked_doors.sanctum == true)
    assert(adapter.primary.version == 21 and adapter.backup.version == 3)
end)
test("version four profiles migrate recruitment state", function()
    local old = profiles.new()
    old.version = 4
    old.recruitment_cycle = nil
    old.recruitment_candidates = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.recruitment_cycle == 0)
    assert(type(loaded.recruitment_candidates) == "table" and #loaded.recruitment_candidates == 0)
    assert(adapter.primary.version == 21 and adapter.backup.version == 4)
end)
test("version five profiles migrate character and memorial history", function()
    local old = profiles.new()
    old.version = 5
    local hero = profiles.recruit(old, "Dain", "knight")
    hero.history = nil
    old.memorial = { { id = "legacy-dead", name = "Old Mara", class_id = "rogue", level = 3 } }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21)
    assert(type(loaded.roster[1].history) == "table" and #loaded.roster[1].history == 0)
    assert(type(loaded.memorial[1].history) == "table" and loaded.memorial[1].cause == "Unknown")
    assert(adapter.primary.version == 21 and adapter.backup.version == 5)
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
    assert(loaded.version == 21)
    assert(loaded.active_expedition.hazards.ossuary == "disarmed")
    assert(adapter.primary.version == 21 and adapter.backup.version == 6)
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
    assert(loaded.version == 21)
    assert(loaded.active_expedition.objectives.discover_ossuary == true)
    assert(adapter.primary.version == 21 and adapter.backup.version == 7)
end)
test("version eight active expeditions migrate interaction state", function()
    local old = profiles.new()
    old.version = 8
    local hero = profiles.recruit(old, "Dain", "knight")
    hero.status = "deployed"
    old.active_expedition = {
        id = "expedition-19", character_id = hero.id, dungeon_id = "catacombs",
        room_id = "sanctum", state = "active",
        objectives = { silence_grave_watcher = true, recover_iron_sword = false, discover_ossuary = false },
        visited = { entrance = true, crypt = true, sanctum = true }, discovered = {},
        collected_rooms = {}, loot = {}, unlocked_doors = { sanctum = true }, hazards = {}
    }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and type(loaded.active_expedition.interactions) == "table")
    assert(next(loaded.active_expedition.interactions) == nil)
    assert(loaded.active_expedition.objectives.seal_reliquary == false)
    assert(adapter.primary.version == 21 and adapter.backup.version == 8)
end)
test("version nine profiles initialize the economy transaction ledger", function()
    local old = profiles.new()
    old.version = 9
    old.economy_transactions = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and type(loaded.economy_transactions) == "table")
    assert(next(loaded.economy_transactions) == nil)
    assert(adapter.primary.version == 21 and adapter.backup.version == 9)
end)
test("version ten profiles initialize training hall facilities", function()
    local old = profiles.new()
    old.version = 10
    old.facilities = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.facilities.training_hall == 0)
    assert(adapter.primary.version == 21 and adapter.backup.version == 10)
end)
test("version eleven profiles initialize persistent character injuries", function()
    local old = profiles.new()
    old.version = 11
    local hero = profiles.recruit(old, "Mara", "knight")
    hero.injuries = nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and type(loaded.roster[1].injuries) == "table")
    assert(#loaded.roster[1].injuries == 0)
    assert(adapter.primary.version == 21 and adapter.backup.version == 11)
end)
test("version twelve profiles initialize persistent character traits", function()
    local old = profiles.new()
    old.version = 12
    local hero = profiles.recruit(old, "Mara", "knight")
    hero.trait_id = nil
    local candidate = { id = "legacy-candidate", name = "Old Tomas", class_id = "rogue" }
    old.recruitment_candidates = { candidate }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.roster[1].trait_id == "unremarkable")
    assert(loaded.recruitment_candidates[1].trait_id == "unremarkable")
    assert(adapter.primary.version == 21 and adapter.backup.version == 12)
end)
test("version thirteen active expeditions gain newly added objectives", function()
    local old = profiles.new()
    old.version = 13
    local hero = profiles.recruit(old, "Mara", "knight")
    local run = require("game.services.expedition").start(old, hero.id, "catacombs")
    run.objectives.rescue_prisoner = nil
    old.active_expedition = run
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.active_expedition.objectives.rescue_prisoner == false)
    assert(adapter.primary.version == 21 and adapter.backup.version == 13)
end)
test("version fourteen active expeditions migrate defeated-room state", function()
    local old = profiles.new()
    old.version = 14
    local hero = profiles.recruit(old, "Mara", "knight")
    local run = require("game.services.expedition").start(old, hero.id, "catacombs")
    run.room_id = "crypt"
    run.combat = { state = "won", enemy = { id = "grave_watcher" } }
    run.defeated_enemies = nil
    old.active_expedition = run
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.active_expedition.defeated_enemies.crypt == true)
    assert(adapter.primary.version == 21 and adapter.backup.version == 14)
end)
test("version fifteen active expeditions gain the Cell Warden objective", function()
    local old = profiles.new()
    old.version = 15
    local hero = profiles.recruit(old, "Mara", "knight")
    local run = require("game.services.expedition").start(old, hero.id, "catacombs")
    run.objectives.silence_cell_warden = nil
    old.active_expedition = run
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.active_expedition.objectives.silence_cell_warden == false)
    assert(adapter.primary.version == 21 and adapter.backup.version == 15)
end)
test("version sixteen active expeditions initialize pending hazard statuses", function()
    local old = profiles.new()
    old.version = 16
    local hero = profiles.recruit(old, "Mara", "knight")
    local run = require("game.services.expedition").start(old, hero.id, "drowned_chapel")
    run.pending_statuses = nil
    old.active_expedition = run
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and type(loaded.active_expedition.pending_statuses) == "table")
    assert(adapter.primary.version == 21 and adapter.backup.version == 16)
end)
test("version seventeen memorial records gain final-state snapshot fields", function()
    local old = profiles.new()
    old.version = 17
    old.memorial = { { id = "adventurer-1", name = "Mara", class_id = "knight", level = 2, cause = "Killed", history = {} } }
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    local record = loaded.memorial[1]
    assert(loaded.version == 21 and record.trait_id == "unremarkable")
    assert(type(record.final_stats) == "table" and type(record.equipment) == "table" and type(record.injuries) == "table")
    assert(adapter.primary.version == 21 and adapter.backup.version == 17)
end)
test("version eighteen profiles gain founder-town progression and service state", function()
    local old = profiles.new()
    old.version = 18
    old.deepest_depth, old.town_rank = nil, nil
    old.facilities.town_hall = nil
    local hero = profiles.recruit(old, "Mara", "knight")
    hero.quirk_id, hero.banked_experience, hero.stress = nil, nil, nil
    hero.skills, hero.gear_upgrades = nil, nil
    local adapter = adapter_for(old, nil)
    local loaded = saves.load(adapter)
    local recovered = loaded.roster[1]
    assert(loaded.version == 21 and loaded.deepest_depth == 0 and loaded.town_rank == "F")
    assert(loaded.facilities.town_hall == 0 and recovered.quirk_id == "homesick")
    assert(recovered.banked_experience == 0 and recovered.stress == 0)
    assert(type(recovered.skills) == "table" and type(recovered.gear_upgrades) == "table")
    assert(adapter.primary.version == 21 and adapter.backup.version == 18)
end)

test("version twenty town saves gain cumulative extracted-depth progression", function()
    local old = profiles.new()
    old.version = 20
    old.deepest_depth, old.town_rank, old.town_progress_depth = 4, "D", nil
    local loaded = save_migrations.migrate(old)
    assert(loaded.version == 21 and loaded.town_progress_depth == 4 and loaded.town_rank == "D")
    profiles.validate(loaded)
end)
test("corrupt primary profile recovers from a valid backup", function()
    local backup = profiles.new()
    backup.version = 1
    backup.next_expedition_id = nil
    local adapter = adapter_for({ version = 99 }, backup)
    local loaded = saves.load(adapter)
    assert(loaded.version == 21 and loaded.next_expedition_id == 1)
    assert(adapter.primary.version == 21)
    assert(adapter.backup.version == 1)
end)
test("missing primary and backup create a new profile", function()
    local adapter = adapter_for(nil, nil)
    local loaded = saves.load(adapter)
    assert(loaded.version == profiles.SAVE_VERSION and #loaded.roster == 0)
end)
test("empty Defold save tables on first launch create and persist a fresh profile", function()
    local adapter = adapter_for({}, {})
    local loaded = saves.load(adapter)
    assert(loaded.version == profiles.SAVE_VERSION and #loaded.roster == 0)
    assert(loaded.gold == 100)
    assert(saves.save(adapter, loaded))
    assert(adapter.primary.version == profiles.SAVE_VERSION)
end)
test("empty primary and backup are treated as missing but non-empty invalid data is rejected", function()
    local adapter = adapter_for({}, { version = 88 })
    assert(not pcall(saves.load, adapter))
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
