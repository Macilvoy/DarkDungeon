package.path = "./?.lua;./?/init.lua;" .. package.path
local application = require "game.services.application"
local characters = require "game.domain.character"
local app
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function find(id)
    for _, hero in ipairs(app.profile.roster) do if hero.id == id then return hero end end
end
local now, stored = 100, nil
local adapter = { save = function(_, value) stored = copy(value); return true end, load = function() return copy(stored) end }
app = application.new(adapter, { clock = function() return now end })
assert(app.profile.town_progress_depth == 0 and application.town_status(app).rank == "F")
for _ = 1, 4 do application.town_status(app) end
local offered = application.recruitment_candidates(app)
local knight = application.recruit_candidate(app, offered[1].id)
application.select_character(app, knight.id)
knight.health = knight.health - 5
characters.add_injury(knight, "wounded")
local cost = application.town_sanitarium(app, knight.id, "treat", "wounded", "care-1")
assert(cost > 0 and not characters.has_injury(knight, "wounded"))
assert(knight.status == "resting" and app.profile.selected_character_id == nil)
assert(not pcall(application.select_character, app, knight.id))
characters.add_injury(knight, "lost_arm")
now = now + 61
assert(application.tick(app))
application.select_character(app, knight.id)
assert(not pcall(application.town_sanitarium, app, knight.id, "treat", "lost_arm", "care-permanent"))
knight = find(knight.id)

local rogue_candidate
for _, candidate in ipairs(application.recruitment_candidates(app)) do if candidate.class_id == "rogue" then rogue_candidate = candidate end end
local rogue = application.recruit_candidate(app, rogue_candidate.id)
rogue.quirk_id, rogue.stress = "faithless", 30
assert(not pcall(application.town_relieve, app, rogue.id, "chapel", nil, "chapel-faithless"))
rogue = find(rogue.id)
knight = find(knight.id)
application.town_relieve(app, rogue.id, "tavern", nil, "tavern-faithless")
assert(rogue.stress == 5 and rogue.status == "resting")
now = now + 46
application.tick(app)

-- Upgrades and trade remain service mutations; equipment upgrade affects only its slot's stat.
app.profile.gold = 1000
application.equip(app, knight.id, "rusty_sword")
application.blacksmith_upgrade(app, knight.id, "weapon", "smith-1")
assert(knight.gear_upgrades.weapon == 1 and knight.status == "resting")
now = now + 21
application.tick(app)
application.guild_skill(app, knight.id, "weapon_mastery", "skill-1")
assert(knight.skills.weapon_mastery == 1)
now = now + 26
application.tick(app)
application.wagon_trade(app, "buy", "copper_charm", 1, "wagon-buy")
assert(app.profile.inventory.copper_charm == 1)
application.sell_item(app, "bandage", "market-sell")
assert(app.profile.inventory.bandage == 1)

knight.banked_experience = 120
local previous_level, previous_experience = knight.level, knight.experience
local banked = application.hotel_rest(app, knight.id, "hotel-1")
assert(banked == 120 and knight.banked_experience == 0)
assert(knight.level > previous_level or knight.experience > previous_experience)
assert(knight.status == "resting")
now = now + 31
application.tick(app)
assert(knight.status == "available")

-- Town ranks use cumulative extracted depth and Town Hall upgrades expand the
-- current rank quota explicitly. A non-extraction cannot advance the rank.
local progress_before = app.profile.town_progress_depth
application.bind_party_character(app, "party-rank", "player-rank", knight.id)
application.commit_party_result(app, { operation_id = "party-rank-retreat", party_id = "party-rank", player_id = "player-rank",
    character_id = knight.id, outcome = "retreated", dungeon_id = "catacombs", depth = 5, gold_reward = 0,
    loot = {}, experience_awarded = 0, health = knight.health, max_health = knight.stats.max_health })
assert(app.profile.town_progress_depth == progress_before)

for index = 1, 4 do
    application.bind_party_character(app, "party-rank-" .. index, "player-rank-" .. index, knight.id)
    application.commit_party_result(app, { operation_id = "party-rank-extract-" .. index, party_id = "party-rank-" .. index,
        player_id = "player-rank-" .. index, character_id = knight.id, outcome = "extracted", dungeon_id = "catacombs",
        depth = 4, gold_reward = 0, loot = {}, experience_awarded = 0, health = knight.health, max_health = knight.stats.max_health })
end
assert(application.town_status(app).rank == "S")
assert(application.town_status(app).roster_capacity == 8, "rank quota still requires Town Hall upgrades")
assert(application.hub_workflow(app).town_rank == "S", "Refuge recruitment must use accumulated town rank")
application.upgrade_town_hall(app, "rank-hall-1")
assert(application.town_status(app).roster_capacity == 10)
assert(application.hub_workflow(app).roster_capacity == 10)
local town_domain = require "game.domain.town"
assert(town_domain.challenge("S").health > town_domain.challenge("F").health)
assert(town_domain.rare_loot("S", 3, 3) ~= town_domain.rare_loot("F", 3, 3))
local solo = require "game.services.solo_run"
local rank_profile = require "game.services.profile".new()
local rank_hero = require "game.services.profile".recruit(rank_profile, "Rank Test", "knight")
rank_profile.town_rank, rank_profile.town_progress_depth = "S", 12
local rank_run = solo.start(rank_profile, rank_hero.id, "catacombs")
local _, rank_encounter = solo.move(rank_run, "crypt")
assert(rank_encounter.enemy.health == 30, "rank scaling must reach the active dungeon encounter")

-- Explicit result identity is required and replaying a committed operation is idempotent.
application.select_character(app, knight.id)
application.bind_party_character(app, "party-a", "player-a", knight.id)
local record = { operation_id = "party-a:player-a", party_id = "party-a", player_id = "player-a", character_id = knight.id,
    outcome = "extracted", dungeon_id = "catacombs", depth = 2, gold_reward = 0, loot = {}, experience_awarded = 20,
    stress = 0, health = knight.health - 3, max_health = knight.stats.max_health, room_id = "sanctum" }
local committed = application.commit_party_result(app, record)
local bank_after = knight.banked_experience
local replay = application.commit_party_result(app, record)
assert(replay.operation_id == committed.operation_id and knight.banked_experience == bank_after)
assert(knight.health == record.health)
assert(not pcall(application.commit_party_result, app, { operation_id = "party-a:wrong", party_id = "party-a", player_id = "wrong", character_id = knight.id,
    outcome = "extracted", dungeon_id = "catacombs", depth = 1, loot = {} }))
print("All town service and party recovery tests passed.")
