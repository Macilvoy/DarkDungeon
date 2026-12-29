package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local characters = require "game.domain.character"
local memorial = require "game.services.memorial"
local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end
test("character history and memorial capture a permanent loss", function()
    local profile = profiles.new()
    local hero = profiles.recruit(profile, "Mara", "knight")
    characters.add_experience(hero, 100)
    profiles.deploy(profile, hero.id, { expedition_id = "expedition-1", dungeon_id = "catacombs" })
    profiles.return_from_expedition(profile, hero.id, "dead", {
        expedition_id = "expedition-1", dungeon_id = "catacombs",
        cause = "Killed by Grave Watcher", objectives = { silence_grave_watcher = false }
    })
    assert(hero.status == "dead" and hero.level == 2)
    local history = memorial.history(profile, hero.id)
    assert(history[1].type == "recruited")
    assert(history[2].type == "level_up" and history[2].level == 2)
    assert(history[3].type == "deployed" and history[3].expedition_id == "expedition-1")
    assert(history[4].type == "dead" and history[4].cause == "Killed by Grave Watcher")
    local record = memorial.find(profile, hero.id)
    assert(record.cause == "Killed by Grave Watcher")
    assert(record.dungeon_id == "catacombs" and record.expedition_id == "expedition-1")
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
    assert(profile.memorial[1].final_stats.max_health == nil and profile.memorial[1].equipment.weapon == nil)
    assert(hero.history[1].type == "recruited")
    assert(memorial.find(profile, "missing") == nil)
    assert(memorial.history(profile, "missing") == nil)
end)
print("All memorial/history tests passed.")
