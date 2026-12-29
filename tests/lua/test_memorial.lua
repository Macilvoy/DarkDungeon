package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local characters = require "game.domain.character"
local memorial = require "game.services.memorial"
local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end
test("character history and memorial capture a permanent last stand", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight", "steadfast")
    profiles.equip(profile, hero.id, "rusty_sword")
    characters.add_experience(hero, 100)
    characters.add_injury(hero, "wounded")
    hero.health = 3
    profiles.deploy(profile, hero.id, { expedition_id = "expedition-1", dungeon_id = "catacombs" })
    profiles.return_from_expedition(profile, hero.id, "dead", {
        expedition_id = "expedition-1", dungeon_id = "catacombs",
        cause = "Killed by Grave Watcher", objectives = { silence_grave_watcher = false },
        room_id = "crypt", enemy_id = "grave_watcher",
    })
    assert(hero.status == "dead" and hero.level == 2)
    local history = memorial.history(profile, hero.id)
    assert(history[1].type == "recruited")
    assert(history[2].type == "equipped" and history[2].item_id == "rusty_sword")
    assert(history[3].type == "level_up" and history[3].level == 2)
    assert(history[#history].type == "dead" and history[#history].cause == "Killed by Grave Watcher")
    local record = memorial.find(profile, hero.id)
    assert(record.cause == "Killed by Grave Watcher")
    assert(record.dungeon_id == "catacombs" and record.expedition_id == "expedition-1")
    assert(record.trait_id == "steadfast" and record.final_health == 3)
    assert(record.final_stats.max_health == 30 and record.equipment.weapon == "rusty_sword")
    assert(record.injuries[1] == "wounded" and record.room_id == "crypt" and record.enemy_id == "grave_watcher")
    assert(#memorial.list(profile) == 1)
    profiles.validate(profile)
end)
test("memorial and history queries return defensive copies", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Oren", "rogue")
    profiles.deploy(profile, hero.id)
    profiles.return_from_expedition(profile, hero.id, "dead")
    local record = memorial.find(profile, hero.id)
    record.name = "Tampered"
    record.final_stats.max_health = -100
    record.equipment.weapon = "tampered"
    local history = memorial.history(profile, hero.id)
    history[1].type = "tampered"
    assert(profile.memorial[1].name == "Oren")
    assert(profile.memorial[1].final_stats.max_health == 22 and profile.memorial[1].equipment.weapon == nil)
    assert(hero.history[1].type == "recruited")
    assert(memorial.find(profile, "missing") == nil)
    assert(memorial.history(profile, "missing") == nil)
end)
print("All memorial/history tests passed.")
