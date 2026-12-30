package.path = "./?.lua;./?/init.lua;" .. package.path
local application = require "game.services.application"
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function company()
    local stored
    local adapter = { save = function(_, value) stored = copy(value); return true end, load = function() return copy(stored) end }
    local app = application.new(adapter)
    local candidate = application.recruitment_candidates(app)[1]
    local hero = application.recruit_candidate(app, candidate.id)
    application.select_character(app, hero.id)
    return app, adapter
end

local app = company()
local options = application.expedition_options(app)
assert(#options == 3 and options[1].id == "catacombs_normal")
local run = application.start_mode(app, "catacombs_task")
assert(run.finish_type == "task" and run.dungeon_id == "catacombs")
run.room_id = "sanctum" -- isolate the finish gate from navigation/combat
local status = require("game.services.solo_run").finish_status(run)
assert(not status.ready)
assert(not pcall(application.extract, app, "task-early"))
application.interact(app, "seal_reliquary")
assert(require("game.services.solo_run").finish_status(app.active_run).ready)
assert(application.extract(app, "task-finished").outcome == "extracted")
assert(#application.expedition_options(app) == 3)

local boss_app = company()
assert(application.expedition_options(boss_app)[1].id == "catacombs_normal")
local boss = application.start_mode(boss_app, "catacombs_task")
-- Starting advances the cycle; another company exercises the Chapel boss finish directly.
local chapel_app = company()
local chapel = application.start_mode(chapel_app, "drowned_chapel_boss")
assert(chapel.finish_type == "boss")
chapel.room_id = "sanctuary"
assert(not require("game.services.solo_run").finish_status(chapel).ready)
assert(not pcall(application.extract, chapel_app, "boss-early"))
chapel_app.active_run.defeated_enemies.sanctuary = true
assert(require("game.services.solo_run").finish_status(chapel_app.active_run).ready)
assert(application.extract(chapel_app, "boss-finished").outcome == "extracted")

local legacy = company()
local old_run = application.start_expedition(legacy, "drowned_chapel")
old_run.room_id = "sanctuary"
assert(old_run.finish_type == "legacy")
assert(application.extract(legacy, "legacy-exit").outcome == "extracted")
print("All expedition mode tests passed.")
