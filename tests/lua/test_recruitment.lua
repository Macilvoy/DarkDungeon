package.path = "./?.lua;./?/init.lua;" .. package.path
local profiles = require "game.services.profile"
local recruitment = require "game.services.recruitment"
local application = require "game.services.application"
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
test("first recruitment is free and later recruits have a cost", function()
    local profile = profiles.new()
    local candidates = recruitment.get_candidates(profile)
    assert(#candidates == 3)
    assert(candidates[1].class_id == "knight" and candidates[2].class_id == "rogue" and candidates[3].class_id == "cleric")
    assert(candidates[1].trait_id == "steadfast" and candidates[1].trait_name == "Steadfast")
    assert(candidates[2].trait_id == "aggressive" and candidates[2].trait_description:match("Hits harder"))
    local first, first_cost = recruitment.recruit_candidate(profile, candidates[2].id)
    assert(first.class_id == "rogue" and first.name == "Oren" and first_cost == 0)
    assert(first.trait_id == candidates[2].trait_id and first.stats.power == 9 and first.stats.defense == 1)
    assert(profile.gold == 100 and #profile.roster == 1)
    local remaining = recruitment.get_candidates(profile)
    assert(#remaining == 2 and remaining[1].cost == 50)
    local second, second_cost = recruitment.recruit_candidate(profile, remaining[1].id)
    assert(second_cost == 50 and second.status == "available" and profile.gold == 50)
    assert(not pcall(recruitment.recruit_candidate, profile, candidates[2].id))
end)
test("candidate pools rotate only after the current pool is exhausted", function()
    local profile = profiles.new()
    local first_pool = recruitment.get_candidates(profile)
    local first_id = first_pool[1].id
    for _, candidate in ipairs(first_pool) do recruitment.recruit_candidate(profile, candidate.id) end
    assert(#profile.recruitment_candidates == 0)
    local next_pool = recruitment.get_candidates(profile)
    assert(#next_pool == 3 and next_pool[1].id ~= first_id)
    assert(next_pool[1].name == "Tomas" and next_pool[1].cost == 50)
end)
test("candidate pool persists and reloads through the application service", function()
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(stored) end
    }
    local app = application.new(adapter)
    local candidates = application.recruitment_candidates(app)
    local resumed = application.new(adapter)
    local restored = application.recruitment_candidates(resumed)
    assert(candidates[1].id == restored[1].id and #restored == 3)
    local hero, cost = application.recruit_candidate(resumed, candidates[1].id)
    assert(hero.name == candidates[1].name and cost == 0)
    local loaded = application.new(adapter)
    assert(#loaded.profile.roster == 1 and #loaded.profile.recruitment_candidates == 2)
end)
test("roster cap counts living adventurers and allows replacement after death", function()
    local profile = profiles.new()
    for i = 1, 8 do profiles.recruit(profile, "Adventurer " .. tostring(i), "knight") end
    assert(not pcall(profiles.recruit, profile, "Ninth", "rogue"))
    assert(#recruitment.get_candidates(profile) == 0)
    assert(not pcall(recruitment.recruit_candidate, profile, "candidate-1-knight"))
    local first = profile.roster[1]
    profiles.deploy(profile, first.id)
    profiles.return_from_expedition(profile, first.id, "dead")
    local replacement = profiles.recruit(profile, "Replacement", "rogue")
    assert(replacement.status == "available" and profiles.roster_count(profile) == 8)
    assert(#profile.roster == 9)
    assert(#recruitment.get_candidates(profile) == 0)
    profiles.validate(profile)
end)
test("legacy rosters above the new cap remain loadable", function()
    local profile = profiles.new()
    profile.version = 4
    local character = require "game.domain.character"
    for i = 1, 9 do
        table.insert(profile.roster, character.create("legacy-" .. tostring(i), "Legacy " .. tostring(i), "knight"))
    end
    local stored
    local adapter = {
        save = function(key, value) stored = copy(value); return true end,
        load = function() return copy(profile) end,
        save_backup = function(key, value) return true end,
        load_backup = function() return nil end
    }
    local loaded = application.new(adapter)
    assert(loaded.profile.version == profiles.SAVE_VERSION)
    assert(#loaded.profile.roster == 9 and profiles.roster_count(loaded.profile) == 9)
    assert(#application.recruitment_candidates(loaded) == 0)
end)
test("insufficient gold does not consume a candidate", function()
    local profile = profiles.new()
    local candidates = recruitment.get_candidates(profile)
    recruitment.recruit_candidate(profile, candidates[1].id)
    profile.gold = 0
    local remaining = recruitment.get_candidates(profile)
    local candidate_id = remaining[1].id
    assert(not pcall(recruitment.recruit_candidate, profile, candidate_id))
    assert(profile.recruitment_candidates[1].id == candidate_id)
end)

test("emergency recruitment remains free after the entire company is lost", function()
    local profile = profiles.new()
    local fallen = profiles.recruit(profile, "The Fallen", "knight")
    profiles.deploy(profile, fallen.id)
    profiles.return_from_expedition(profile, fallen.id, "dead", {
        expedition_id = "expedition-test", dungeon_id = "catacombs", cause = "Killed by Grave Watcher", room_id = "crypt"
    })
    profile.gold = 0
    local candidates = recruitment.get_candidates(profile)
    assert(#candidates == 3 and candidates[1].cost == 0)
    local recruited, cost = recruitment.recruit_candidate(profile, candidates[1].id)
    assert(recruited.status == "available" and cost == 0)
    assert(profile.gold == 0 and profiles.roster_count(profile) == 1)
end)
print("All recruitment system tests passed.")
