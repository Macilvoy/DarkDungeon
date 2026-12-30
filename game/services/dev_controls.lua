local application = require "game.services.application"
local hub = require "game.services.hub"
local items = require "game.domain.items"
local classes = require "game.domain.classes"
local traits = require "game.domain.traits"
local town_domain = require "game.domain.town"
local town_services = require "game.services.town"
local quirks = require "game.domain.quirks"
local skills = require "game.domain.skills"
local M = {}

local function safe_field(value)
    local cleaned = tostring(value == nil and "" or value):gsub("[|\r\n]", " ")
    return cleaned
end

local function history_summary(event)
    local kind = event.type or "event"
    if kind == "recruited" then return "Joined the company as " .. tostring(event.class_id or "an adventurer") .. "." end
    if kind == "renamed" then return "Name changed from " .. tostring(event.previous_name or "Unknown") .. " to " .. tostring(event.name or "Unknown") .. "." end
    if kind == "deployed" then return "Departed for " .. tostring(event.dungeon_id or "an unknown dungeon") .. "." end
    if kind == "extracted" or kind == "retreated" then
        return (kind == "extracted" and "Returned from " or "Retreated from ") .. tostring(event.dungeon_id or "the expedition") .. "."
    end
    if kind == "dead" then return "Fell in " .. tostring(event.dungeon_id or "the dungeon") .. " / " .. tostring(event.room_id or "unknown room") .. ": " .. tostring(event.cause or "Unknown") .. "." end
    if kind == "equipped" then
        local item = items.get(event.item_id or "")
        return "Equipped " .. (item and item.name or tostring(event.item_id or "equipment")) .. "."
    end
    if kind == "level_up" then return "Reached level " .. tostring(event.level or "?") .. "." end
    if kind == "injury" then return "Sustained " .. tostring(event.injury_id or "an injury") .. "." end
    if kind == "injury_treated" then return "Treated " .. tostring(event.injury_id or "an injury") .. "." end
    return kind:gsub("_", " ") .. "."
end

M.INSTRUCTIONS = {
    "R open recruitment; choose a candidate, then select them from the roster",
    "K buy a disarm kit (in the hub)",
    "S start the Catacombs; B start the Drowned Chapel",
    "Move forward through the available passage. At a junction, choose one of the forward routes.",
    "A attack; Q class ability; G guard; H bandage. Enemy turns resolve automatically after your action.",
    "L collect room loot; J discover a room; D disarm a hazard; F trigger a hazard",
    "O unlock the Sanctum door; P seal the reliquary; V free the prisoner; N silence the chapel bell; X extract at the exit; I print status; Esc quit",
}

function M.status(app)
    local workflow = application.hub_workflow(app)
    local town = application.town_status(app)
    local hero
    for _, entry in ipairs(app.profile.roster) do
        if entry.id == (app.active_run and app.active_run.character_id or workflow.selected_character_id) then
            hero = entry
            break
        end
    end
    local lines = {
        "workflow=" .. workflow.state,
        "gold=" .. tostring(app.profile.gold),
        "roster=" .. tostring(require("game.services.profile").roster_count(app.profile)),
        "can_recruit=" .. tostring(workflow.can_recruit),
        "selected_character=" .. tostring(workflow.selected_character_id ~= nil),
        "selected_id=" .. tostring(workflow.selected_character_id or ""),
        "first_recruitment=" .. tostring((app.profile.next_character_id or 1) == 1 and #(app.profile.memorial or {}) == 0),
        "town_rank=" .. town.rank,
        "town_depth=" .. tostring(town.progression_depth),
        "town_deepest_run_depth=" .. tostring(town.deepest_depth),
        "town_capacity=" .. tostring(town.roster_capacity),
        "town_hall_level=" .. tostring(town.hall_level),
        "town_next_rank=" .. (town.next_rank and town.next_rank.id or "MAX"),
        "town_next_depth=" .. (town.next_rank and tostring(town.next_rank.depth) or "MAX"),
        "party_binding_id=" .. safe_field(app.profile.party_binding and app.profile.party_binding.party_id or ""),
        "party_binding_player_id=" .. safe_field(app.profile.party_binding and app.profile.party_binding.player_id or ""),
        "party_binding_character_id=" .. safe_field(app.profile.party_binding and app.profile.party_binding.character_id or ""),
    }
    if not app.active_run and not app.profile.party_binding then
        for _, option in ipairs(application.expedition_options(app)) do
            table.insert(lines, "expedition_option=" .. table.concat({option.id, safe_field(option.label), option.dungeon_id, option.finish_type}, "|"))
        end
    end
    local upgrade_ok, hall_cost = pcall(town_domain.hall_upgrade_cost, town.rank, town.hall_level)
    table.insert(lines, "town_upgrade_cost=" .. (upgrade_ok and tostring(hall_cost) or "MAX"))
    for _, entry in ipairs(app.profile.roster) do
        local injury_fields = {}
        for _, injury_id in ipairs(entry.injuries or {}) do
            local definition = require("game.domain.character").injury_definition(injury_id)
            table.insert(injury_fields, injury_id .. ":" .. (definition and definition.permanent and "permanent" or "treatable"))
        end
        local remaining = entry.status == "resting" and math.max(0, math.ceil((entry.unavailable_until or app.clock()) - app.clock())) or 0
        table.insert(lines, "town_character=" .. table.concat({
            safe_field(entry.id), safe_field(entry.name), safe_field(entry.class_id), safe_field(entry.status),
            tostring(entry.health), tostring(entry.stats.max_health), tostring(entry.level or 1), tostring(entry.stress or 0),
            safe_field(entry.quirk_id or "none"), safe_field(table.concat(injury_fields, ",")),
            tostring(entry.banked_experience or 0), tostring(remaining), safe_field(entry.service_id or ""), town.rank,
        }, "|"))
        table.insert(lines, "town_equipment=" .. table.concat({safe_field(entry.id),
            safe_field(entry.equipment.weapon or ""), safe_field(entry.equipment.armor or ""),
            tostring((entry.gear_upgrades or {}).weapon or 0), tostring((entry.gear_upgrades or {}).armor or 0)}, "|"))
        if entry.status ~= "dead" then
            table.insert(lines, "member=" .. table.concat({
                entry.id, entry.name, entry.class_id, entry.status,
                tostring(entry.health), tostring(entry.stats.max_health), tostring(entry.level or 1),
                tostring(entry.id == app.profile.selected_character_id)
            }, "|"))
            local trait = traits.get(entry.trait_id) or {}
            local weapon = items.get(entry.equipment.weapon) or {}
            local armor = items.get(entry.equipment.armor) or {}
            table.insert(lines, "character=" .. table.concat({
                safe_field(entry.id), safe_field(entry.name), safe_field(entry.class_id),
                safe_field(trait.name or entry.trait_id), safe_field(trait.description),
                tostring(entry.level or 1), tostring(entry.experience or 0),
                tostring((entry.level or 1) * 100), tostring(entry.health), tostring(entry.stats.max_health),
                tostring(entry.stats.power + (weapon.power or 0)), tostring(entry.stats.defense + (armor.defense or 0)),
                tostring(entry.stats.speed), safe_field(weapon.name or "Unarmed"), safe_field(armor.name or "No armor"),
                safe_field(entry.status), safe_field(table.concat(entry.injuries or {}, ", "))
            }, "|"))
            for skill_id, definition in pairs(skills.definitions) do
                local rank = (entry.skills or {})[skill_id] or 0
                table.insert(lines, "town_skill=" .. table.concat({safe_field(entry.id), skill_id, safe_field(definition.name), tostring(rank),
                    tostring(definition.max_rank), rank >= definition.max_rank and "MAX" or tostring(definition.base_cost * (rank + 1))}, "|"))
            end
            for index = math.max(1, #(entry.history or {}) - 9), #(entry.history or {}) do
                local event = entry.history[index]
                table.insert(lines, "history=" .. safe_field(entry.id) .. "|" .. safe_field(history_summary(event)))
            end
        end
    end
    for _, entry in ipairs(app.profile.memorial) do
        table.insert(lines, "fallen=" .. table.concat({
            entry.id, entry.name, entry.class_id, entry.cause or "Unknown",
            entry.dungeon_id or "Unknown", entry.room_id or "Unknown"
        }, "|"))
    end
    for facility, level in pairs(app.profile.facilities or {}) do
        table.insert(lines, "facility=" .. facility .. "|" .. tostring(level))
    end
    if workflow.can_recruit then
        local candidates = #app.profile.recruitment_candidates > 0
            and require("game.services.recruitment").get_candidates(app.profile)
            or application.recruitment_candidates(app)
        for _, candidate in ipairs(candidates) do
            table.insert(lines, "candidate=" .. candidate.id .. "|" .. candidate.name .. "|" .. candidate.class_id .. "|" .. candidate.trait_name .. "|" .. tostring(candidate.cost))
            local quirk = quirks.get(candidate.quirk_id)
            table.insert(lines, "town_candidate=" .. table.concat({safe_field(candidate.id), safe_field(candidate.name),
                safe_field(candidate.class_id), safe_field(candidate.trait_name), safe_field(quirk and quirk.name or candidate.quirk_id), tostring(candidate.cost)}, "|"))
        end
    end
    if hero then
        local weapon = items.get(hero.equipment.weapon) or {}
        local armor = items.get(hero.equipment.armor) or {}
        table.insert(lines, "stats=POWER " .. (hero.stats.power + (weapon.power or 0))
            .. "   /   DEFENSE " .. (hero.stats.defense + (armor.defense or 0)) .. "   /   SPEED " .. hero.stats.speed)
        table.insert(lines, "identity=" .. hero.name .. "   /   " .. hero.class_id .. "   /   LV " .. hero.level)
        table.insert(lines, "health=" .. hero.health .. "/" .. hero.stats.max_health)
        table.insert(lines, "gear=" .. (weapon.name or "Unarmed") .. "   /   " .. (armor.name or "No armor"))
        table.insert(lines, "class=" .. hero.class_id)
        table.insert(lines, "skill=" .. classes.get_ability(hero.class_id).name)
        table.insert(lines, "training=" .. hub.training_cost(app.profile, hero))
        table.insert(lines, "healing=" .. hub.care_cost(app.profile, hero))
        table.insert(lines, "treatment=" .. hub.care_cost(app.profile, hero, "wounded"))
        table.insert(lines, "adventurer=" .. hero.name .. " (" .. hero.class_id .. ", " .. tostring(hero.trait_id or "unremarkable") .. ") HP " .. hero.health .. "/" .. hero.stats.max_health .. " status=" .. hero.status)
        for _, injury_id in ipairs(hero.injuries or {}) do table.insert(lines, "injury=" .. injury_id) end
    end
    if app.active_run then
        local run = app.active_run
        table.insert(lines, "dungeon=" .. run.dungeon_id)
        local room = require("game.domain.dungeons").get(run.dungeon_id).rooms[run.room_id]
        table.insert(lines, "expedition=" .. run.id .. " room=" .. room.name)
        table.insert(lines, "room_id=" .. run.room_id)
        table.insert(lines, "depth=" .. tostring(run.depth or 1))
        table.insert(lines, "inspectable=" .. tostring(room.discovery ~= nil))
        table.insert(lines, "discovered=" .. tostring(run.discovered and run.discovered[run.room_id] == true))
        local current_room = require("game.domain.dungeons").get(run.dungeon_id).rooms[run.room_id]
        table.insert(lines, "loot_available=" .. tostring(current_room.loot ~= nil and not (run.collected_rooms and run.collected_rooms[run.room_id])))
        local exit_status = require("game.services.solo_run").finish_status(run)
        local at_exit = room.exit == true or run.room_id == require("game.domain.dungeons").get(run.dungeon_id).exit_room
        table.insert(lines, "finish_type=" .. safe_field(exit_status.type))
        table.insert(lines, "finish_ready=" .. tostring(exit_status.ready))
        table.insert(lines, "finish_requirement=" .. safe_field(exit_status.requirement))
        table.insert(lines, "finish_reason=" .. safe_field(exit_status.reason))
        table.insert(lines, "exit_locked=" .. tostring(at_exit and not exit_status.ready))
        table.insert(lines, "is_exit=" .. tostring(at_exit and exit_status.ready))
        table.insert(lines, "has_crypt_key=" .. tostring((run.loot and (run.loot.crypt_key or 0) > 0) == true))
        table.insert(lines, "reliquary_sealed=" .. tostring(run.interactions and run.interactions.seal_reliquary == true))
        table.insert(lines, "prisoner_freed=" .. tostring(run.interactions and run.interactions.free_prisoner == true))
        table.insert(lines, "bell_silenced=" .. tostring(run.interactions and run.interactions.silence_bell == true))
        table.insert(lines, "bandage_available=" .. tostring((app.profile.inventory.bandage or 0) > 0 and hero and hero.health < hero.stats.max_health))
        table.insert(lines, "antidote_available=" .. tostring((app.profile.inventory.antidote or 0) > 0 and run.combat and run.combat.statuses.poison ~= nil))
        local ability_used = false
        for _, used in pairs(run.combat and run.combat.abilities_used or {}) do if used then ability_used = true end end
        table.insert(lines, "ability_available=" .. tostring(run.combat ~= nil and not ability_used))
        table.insert(lines, "door_unlocked=" .. tostring(run.unlocked_doors and run.unlocked_doors.sanctum == true))
        local exits = {}
        for _, room_id in ipairs(room.forward_connections or room.connections or {}) do
            if room_id ~= run.previous_room_id then table.insert(exits, room_id) end
        end
        table.sort(exits)
        table.insert(lines, "exits=" .. table.concat(exits, ","))
        table.insert(lines, "forward_exits=" .. table.concat(exits, ","))
        if run.combat then
            table.insert(lines, "enemy_max=" .. room.enemy.health)
            local effects = {}
            if run.combat.enemy.braced then table.insert(effects, "Enemy braced") end
            for id, effect in pairs(run.combat.statuses or {}) do
                table.insert(effects, id .. " " .. tostring(effect.turns or ""))
            end
            table.sort(effects)
            table.insert(lines, "effects=" .. table.concat(effects, " / "))
            table.insert(lines, "enemy=" .. run.combat.enemy.name .. " HP " .. run.combat.enemy.health .. " intent=" .. tostring(run.combat.enemy.intent) .. " state=" .. run.combat.state)
        end
        local hazard = application.inspect_hazard(app)
        if hazard then table.insert(lines, "hazard=" .. hazard.name .. " state=" .. hazard.state .. " damage=" .. hazard.damage .. " warning=" .. hazard.warning) end
        for item, amount in pairs(run.loot or {}) do table.insert(lines, "loot=" .. item .. " x" .. tostring(amount)) end
        for objective, complete in pairs(run.objectives or {}) do table.insert(lines, "objective=" .. objective .. " complete=" .. tostring(complete)) end
    end
    if not app.active_run then
        for id, item in pairs(items.definitions) do
            if item.cost then
                table.insert(lines, "price_" .. id .. "=" .. hub.purchase_price(app.profile, id))
            end
        end
        for _, id in ipairs({"infirmary", "training_hall", "blacksmith", "recruitment_hall"}) do
            local price, level = hub.facility_upgrade_cost(app.profile, id)
            table.insert(lines, "level_" .. id .. "=" .. level)
            if price then table.insert(lines, "upgrade_" .. id .. "=" .. price) end
        end
    end
    table.insert(lines, "disarm_kits=" .. tostring(app.profile.inventory.disarm_kit or 0))
    for item, amount in pairs(app.profile.inventory or {}) do
        if amount > 0 then table.insert(lines, "inventory=" .. item .. " x" .. tostring(amount)) end
    end
    for id, item in pairs(items.definitions) do
        if item.cost then
            table.insert(lines, "town_item=" .. table.concat({id, safe_field(item.name), item.slot,
                tostring(hub.purchase_price(app.profile, id)), tostring(app.profile.inventory[id] or 0)}, "|"))
        end
    end
    return table.concat(lines, "\n")
end

local function resolve_automatic_enemy_turn(app, feedback)
    local run = app.active_run
    if not run or not run.combat or run.combat.state ~= "enemy_turn" then return feedback end
    local damage, state, result, intent = application.enemy_attack(app)
    local response = "Enemy " .. tostring(intent) .. ": "
        .. tostring(damage) .. " damage to your adventurer."
    if result then response = response .. " " .. tostring(result.cause) .. "; the adventurer has fallen."
    elseif state == "won" then response = response .. " The encounter is over."
    end
    return feedback .. "  " .. response
end

local function recruitment_feedback(app, hero, cost)
    local workflow = application.hub_workflow(app)
    if workflow.selected_character_id then
        return "Recruited " .. hero.name .. " the " .. hero.class_id .. " for " .. cost .. " gold. Your current adventurer remains selected."
    end
    return "Recruited " .. hero.name .. " the " .. hero.class_id .. " for " .. cost .. " gold. Select them in the roster before deployment."
end

function M.execute(app, command)
    if command == "status" then return M.status(app) end
    local founder_id, founder_name = command:match("^founder:([^|]+)|(.+)$")
    if founder_id then
        local hero, cost = application.founder_recruit(app, founder_id, founder_name)
        return "Founder " .. hero.name .. " joined the company for " .. cost .. " gold and is selected."
    end
    local stagecoach_id, stagecoach_name = command:match("^stagecoach:([^|]+)|?(.*)$")
    if stagecoach_id then
        local hero, cost = application.recruit_and_name(app, stagecoach_id, stagecoach_name)
        return "Stagecoach recruited " .. hero.name .. " for " .. cost .. " gold."
    end
    local character_id, action = command:match("^sanitarium:heal:([^|]+)$")
    if character_id then
        local cost = application.town_sanitarium(app, character_id, "heal")
        return "Sanitarium restored " .. character_id .. " for " .. cost .. " gold; recovery is in progress."
    end
    local condition_id, injury_id = command:match("^sanitarium:treat:([^|]+)|([^|]+)$")
    if condition_id then
        local cost = application.town_sanitarium(app, condition_id, "treat", injury_id)
        return "Sanitarium treated " .. injury_id .. " for " .. cost .. " gold; recovery is in progress."
    end
    local tavern_id, tavern_quirk = command:match("^tavern:([^|]+)|?(.*)$")
    if tavern_id then
        local cost = application.town_relieve(app, tavern_id, "tavern", tavern_quirk ~= "" and tavern_quirk or nil)
        return "Tavern service completed for " .. cost .. " gold; recovery is in progress."
    end
    local chapel_id, chapel_quirk = command:match("^chapel:([^|]+)|?(.*)$")
    if chapel_id then
        local cost = application.town_relieve(app, chapel_id, "chapel", chapel_quirk ~= "" and chapel_quirk or nil)
        return "Chapel service completed for " .. cost .. " gold; recovery is in progress."
    end
    local smith_equip_id, smith_item = command:match("^blacksmith:equip:([^|]+)|([^|]+)$")
    if smith_equip_id then
        local hero = application.equip(app, smith_equip_id, smith_item)
        return "Blacksmith equipped " .. hero.name .. " with " .. smith_item .. "."
    end
    local smith_upgrade_id, smith_slot = command:match("^blacksmith:upgrade:([^|]+)|([^|]+)$")
    if smith_upgrade_id then
        local cost, level = application.blacksmith_upgrade(app, smith_upgrade_id, smith_slot)
        return "Blacksmith upgraded " .. smith_slot .. " to level " .. level .. " for " .. cost .. " gold; recovery is in progress."
    end
    local guild_id, guild_stat = command:match("^guild:train:([^|]+)|([^|]+)$")
    if guild_id then
        local cost = application.guild_train(app, guild_id, guild_stat)
        return "Guild raised " .. guild_stat .. " for " .. cost .. " gold; recovery is in progress."
    end
    local skill_character, skill_id = command:match("^guild:skill:([^|]+)|([^|]+)$")
    if skill_character then
        local cost, rank = application.guild_skill(app, skill_character, skill_id)
        return "Guild trained " .. skill_id .. " to rank " .. rank .. " for " .. cost .. " gold; recovery is in progress."
    end
    local hotel_id = command:match("^hotel:rest:([^|]+)$")
    if hotel_id then
        local experience = application.hotel_rest(app, hotel_id)
        return "Hotel realized " .. experience .. " banked XP; levels are now applied and recovery is in progress."
    end
    if command == "town_hall:upgrade" then
        local cost, capacity = application.upgrade_town_hall(app)
        return "Town Hall expanded roster capacity to " .. capacity .. " for " .. cost .. " gold."
    end
    local wagon_action, wagon_item = command:match("^wagon:(%a+):([^|]+)$")
    if wagon_action == "buy" or wagon_action == "sell" then
        local cost = application.wagon_trade(app, wagon_action, wagon_item, 1)
        return "Nomad Wagon " .. wagon_action .. " completed for " .. cost .. " gold."
    end
    local market_action, market_item, market_amount = command:match("^market:(%a+):([^|]+)|?(%d*)$")
    if market_action == "buy" or market_action == "sell" then
        local amount = market_action == "buy" and tonumber(market_amount) or 1
        local cost = market_action == "buy" and application.buy_item(app, market_item, amount or 1)
            or application.sell_item(app, market_item)
        return "Market " .. market_action .. " completed for " .. cost .. " gold."
    end
    if command == "graveyard" then
        return tostring(#application.memorial_entries(app)) .. " names are kept in the Graveyard."
    end
    local sale = command:match("^sell:(%w[%w_]*)$")
    local facility = command:match("^upgrade:([%w_]+)$")
    if sale then
        local price = application.sell_item(app, sale)
        return "Sold " .. items.get(sale).name .. " for " .. price .. " gold."
    elseif facility then
        local cost = application.upgrade_facility(app, facility)
        return "Facility upgraded for " .. cost .. " gold."
    elseif command == "heal" or command == "treat" then
        local id = assert(application.hub_workflow(app).selected_character_id, "select an adventurer first")
        if command == "heal" then
            return "Health restored for " .. application.heal(app, id) .. " gold."
        end
        return "Wound treated for " .. application.treat_injury(app, id, "wounded") .. " gold."
    elseif command == "retreat" then
        local run = assert(app.active_run, "there is no active expedition")
        application.retreat(app, "retreat-" .. run.id)
        return "Retreated with your loot. No objective gold."
    end
    local candidate_id = string.match(command, "^recruit_candidate:(.+)$")
    if candidate_id then
        local hero, cost = application.recruit_candidate(app, candidate_id)
        return recruitment_feedback(app, hero, cost)
    elseif command == "recruit" then
        local candidates = application.recruitment_candidates(app)
        local candidate = assert(candidates[1], "no recruitment candidates are available")
        local hero, cost = application.recruit_candidate(app, candidate.id)
        return recruitment_feedback(app, hero, cost)
    elseif string.match(command, "^rename:") then
        local character_id, name = string.match(command, "^rename:([^|]+)|(.+)$")
        assert(character_id and name, "choose a name from the dossier")
        name = name:match("^%s*(.-)%s*$")
        assert(#name >= 2 and #name <= 24 and name:match("^[%a][%a%s%'-]*$"), "name must be 2–24 letters, spaces, apostrophes or hyphens")
        local hero = application.rename(app, character_id, name)
        return "The company remembers " .. hero.name .. "."
    elseif string.match(command, "^select_character:") then
        local character_id = string.match(command, "^select_character:(.+)$")
        local hero = application.select_character(app, character_id)
        return "Selected " .. hero.name .. "."
    elseif string.match(command, "^train:") then
        local stat = string.match(command, "^train:(.+)$")
        local workflow = application.hub_workflow(app)
        local character_id = assert(workflow.selected_character_id, "select an adventurer first")
        local cost = application.train(app, character_id, stat)
        return "Training complete. " .. stat .. " increased for " .. cost .. " gold."
    elseif command == "buy_antidote" then
        local cost = application.buy_item(app, "antidote", 1)
        return "Purchased one antidote for " .. cost .. " gold."
    elseif string.match(command, "^buy:") then
        local item_id = string.match(command, "^buy:(.+)$")
        local cost = application.buy_item(app, item_id, 1)
        return "Purchased " .. item_id .. " for " .. cost .. " gold."
    elseif string.match(command, "^equip:") then
        local item_id = string.match(command, "^equip:(.+)$")
        local workflow = application.hub_workflow(app)
        local hero_id = assert(workflow.selected_character_id, "select an adventurer first")
        application.equip(app, hero_id, item_id)
        return "Equipped " .. item_id .. "."
    elseif command == "equip" then
        local workflow = application.hub_workflow(app)
        local hero_id = assert(workflow.selected_character_id, "select an adventurer first")
        application.equip(app, hero_id, "rusty_sword")
        return "Equipped the rusty sword."
    elseif command == "buy_bandage" then
        local cost = application.buy_item(app, "bandage", 1)
        return "Purchased one bandage for " .. cost .. " gold."
    elseif command == "use_antidote" then
        application.use_antidote(app)
        return resolve_automatic_enemy_turn(app, "The antidote neutralised the poison.")
    elseif command == "buy_kit" then
        local cost = application.buy_item(app, "disarm_kit", 1)
        return "Purchased a disarm kit for " .. cost .. " gold."
    elseif command == "start" then
        local run = application.start_expedition(app, "catacombs")
        return "Started " .. run.id .. " in the Catacombs."
    elseif command == "start_chapel" then
        local run = application.start_expedition(app, "drowned_chapel")
        return "Started " .. run.id .. " in the Drowned Chapel."
    elseif command:match("^start_mode:") then
        local mode_id = assert(command:match("^start_mode:(.+)$"), "expedition option is required")
        local run = application.start_mode(app, mode_id)
        return "Started " .. run.id .. " in " .. require("game.domain.dungeons").get(run.dungeon_id).name .. ". " .. run.finish_type .. " finish."
    elseif command == "entrance" or command == "crypt" or command == "ossuary" or command == "sanctum" or command == "cells" or command == "choir" or command == "sanctuary" or command == "entry" then
        local room_id = command
        local room, encounter = application.move(app, room_id)
        return "Entered " .. room.name .. (encounter and ("; " .. encounter.enemy.name .. " is present.") or ".")
    elseif command == "interact" then
        local interacted, definition = application.interact(app, "seal_reliquary")
        return interacted and ("Interacted with " .. definition.name .. ".") or (definition.name .. " was already sealed.")
    elseif command == "silence_bell" then
        local silenced, definition = application.interact(app, "silence_bell")
        return silenced and ("Silenced " .. definition.name .. ".") or (definition.name .. " was already silenced.")
    elseif command == "discover" then
        return application.discover(app) or "Nothing new to discover here."
    elseif command == "rescue" then
        local rescued, definition = application.interact(app, "free_prisoner")
        return rescued and ("Freed " .. definition.name .. ".") or (definition.name .. " was already freed.")
    elseif command == "attack" then
        local damage, state = application.player_attack(app)
        return resolve_automatic_enemy_turn(app, "Your attack dealt " .. damage .. " damage.")
    elseif command == "ability" then
        local amount, state, result = application.use_ability(app)
        local ability_name = result and result.ability_id or "class ability"
        if result and result.healing then return resolve_automatic_enemy_turn(app, ability_name .. " restored " .. result.healing .. " health.") end
        return resolve_automatic_enemy_turn(app, ability_name .. " dealt " .. amount .. " damage.")
    elseif command == "guard" then
        application.defend(app)
        return resolve_automatic_enemy_turn(app, "You take a defensive stance.")
    elseif command == "enemy" then
        local damage, state, result, intent = application.enemy_attack(app)
        if result then return "Enemy used " .. tostring(intent) .. " for " .. damage .. " damage. " .. result.cause .. "; the character is dead." end
        return "Enemy used " .. tostring(intent) .. " for " .. damage .. " damage; encounter state: " .. state .. "."
    elseif command == "bandage" then
        local healed = application.use_bandage(app)
        return resolve_automatic_enemy_turn(app, "Bandage restored " .. healed .. " health.")
    elseif command == "loot" then
        local room = application.current_room(app)
        if not application.collect_room_loot(app) then return "There is no uncollected loot here." end
        local names = {}
        for id, count in pairs(room.loot) do table.insert(names, items.get(id).name .. " x" .. count) end
        table.sort(names)
        return "Collected " .. table.concat(names, ", ") .. "."
    elseif command == "disarm" then
        local result = application.resolve_hazard(app, "disarm")
        return "Hazard status: " .. result.status .. "."
    elseif command == "trigger" then
        local result = application.resolve_hazard(app, "trigger")
        return "Hazard status: " .. result.status .. "; damage: " .. result.damage .. "."
    elseif command == "door" then
        return application.open_door(app, "sanctum") and "Unlocked the Sanctum door." or "The Sanctum door was already unlocked."
    elseif command == "extract" then
        local run = assert(app.active_run, "there is no active expedition")
        local result = application.extract(app, "debug-extract-" .. run.id)
        return "Extracted successfully. Gold reward: " .. result.gold_reward .. "."
    end
    error("unknown debug command: " .. tostring(command))
end

return M
