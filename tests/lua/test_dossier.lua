-- Dossier status and rename persistence check. Run from the project root.
local application = require "game.services.application"
local controls = require "game.services.dev_controls"
local traits = require "game.domain.traits"

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end

local stored
local adapter = {
    load = function() return copy(stored) end,
    save = function(_, profile) stored = copy(profile); return true end,
}

local app = application.new(adapter)
local candidate = application.recruitment_candidates(app)[1]
local hero = application.recruit_candidate(app, candidate.id)
application.select_character(app, hero.id)
application.equip(app, hero.id, "rusty_sword")
application.rename(app, hero.id, "Mara Vale")

local status = controls.status(app)
assert(status:find("character=" .. hero.id .. "|Mara Vale|", 1, true), "status should serialize the dossier identity")
assert(status:find("|" .. traits.get(hero.trait_id).name .. "|", 1, true), "status should include trait details")
assert(status:find("|Rusty Sword|", 1, true), "status should include equipped gear")
assert(status:find("history=" .. hero.id .. "|Name changed from ", 1, true), "status should include rename history")

local loaded = application.new(adapter)
local persisted = loaded.profile.roster[1]
assert(persisted.name == "Mara Vale", "renamed identity should survive reload")
assert(persisted.history[#persisted.history].type == "renamed", "rename should be part of persistent history")
local before = persisted.name
assert(not pcall(controls.execute, loaded, "rename:" .. hero.id .. "|7 Bad"), "invalid name should be rejected")
assert(loaded.profile.roster[1].name == before, "rejected rename should leave the profile unchanged")

print("PASS dossier status, rename validation, history and reload persistence")
