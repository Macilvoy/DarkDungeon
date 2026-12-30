local M = {}
local town_rules = require "game.domain.town"

local function page(ui, title, subtitle)
    ui.button(133, 1110, 194, 66, "<  TOWN", "screen:town")
    ui.box(360, 1063, 632, 2, ui.C.line, 0.02)
    ui.label(360, 1048, string.upper(title), ui.C.ivory or ui.C.text, 0.94, gui.PIVOT_CENTER)
    ui.label(360, 1006, subtitle, ui.C.muted, 0.48, gui.PIVOT_CENTER)
end

local function service_note(ui, text, y)
    ui.label(360, y or 966, text, ui.C.gold, 0.42, gui.PIVOT_CENTER)
end

local function action(ui, x, y, title, command, color)
    ui.button(x, y, x > 400 and 260 or 560, 88, title, command, color or ui.C.green)
end

local function hero_lookup(s)
    local result = {}
    for _, hero in ipairs(s.town_characters or {}) do result[hero.id] = hero end
    return result
end

local function member_label(ui, x, y, hero, s)
    ui.label(x, y, string.upper(hero.name), ui.C.text, 0.52, gui.PIVOT_W, 0.1, 300)
    ui.label(x, y - 24, string.upper(hero.class_id) .. "  /  " .. hero.status:upper()
        .. "  /  HP " .. hero.health .. "/" .. hero.max_health, ui.C.muted, 0.40, gui.PIVOT_W, 0.1, 520)
end

local function town_row(ui, y, title, detail, commands)
    ui.label(55, y + 22, title, ui.C.text, 0.56, gui.PIVOT_W, 0.1, 380)
    if detail and detail ~= "" then ui.label(55, y - 4, detail, ui.C.muted, 0.40, gui.PIVOT_W, 0.1, 410) end
    for i, entry in ipairs(commands or {}) do
        ui.button(550, y + 4 - (i - 1) * 54, 220, 48, entry.title, entry.command, entry.color or ui.C.green)
    end
end

local function status_rows(ui, s, predicate, draw)
    local rows = {}
    for _, hero in ipairs(s.town_characters or {}) do
        if predicate(hero) then
            table.insert(rows, hero.id == s.selected_id and 1 or #rows+1, hero)
        end
    end
    local row = #rows
    local pages = math.max(1, math.ceil(row/5))
    local current = math.min(s.service_page or 1, pages)
    for i=1,5 do
        local hero = rows[(current-1)*5+i]
        if hero then draw(hero, 873 - (i-1)*147) end
    end
    if current > 1 then ui.button(150,160,210,86,"PREVIOUS","service_page:" .. (current-1)) end
    if current < pages then ui.button(570,160,210,86,"NEXT","service_page:" .. (current+1)) end
    if row == 0 then ui.label(360, 700, "No adventurers are available for this service.", ui.C.muted, 0.60, gui.PIVOT_CENTER) end
end

local function screen_sanitarium(s, ui)
    page(ui, "SANITARIUM", "Heal health and treat temporary injuries or disease.")
    service_note(ui, "CARE COST VARIES WITH MISSING HEALTH OR CONDITION  /  " .. town_rules.SERVICE_SECONDS.sanitarium .. "s")
    status_rows(ui, s, function(hero) return hero.status ~= "dead" end, function(hero, y)
        member_label(ui, 55, y, hero, s)
        local commands = {}
        if hero.status == "available" then
            if hero.health < hero.max_health then table.insert(commands, {title="HEAL", command="sanitarium:heal:" .. hero.id}) end
            local conditions = {}
            for _, condition in ipairs(hero.injuries_list or {}) do
                if not condition.permanent then table.insert(conditions, condition.id) end
            end
            if #conditions > 0 then
                table.insert(commands, {title="TREAT " .. string.upper(conditions[1]), command="sanitarium:treat:" .. hero.id .. "|" .. conditions[1]})
            end
        end
        if hero.status == "resting" then
            ui.label(575, y, "RECOVERS IN " .. hero.available_in .. "s", ui.C.gold, 0.42, gui.PIVOT_CENTER)
        else
            for i, entry in ipairs(commands) do ui.button(550, y + 18 - (i - 1) * 54, 220, 48, entry.title, entry.command, ui.C.green) end
        end
    end)
end

local function screen_relief(s, ui, service)
    local chapel = service == "chapel"
    page(ui, chapel and "CHAPEL" or "TAVERN", chapel and "Quiet prayer eases stress; the faithless cannot enter." or "A hot meal and a warm room ease the strain.")
    service_note(ui, (chapel and "10" or "15") .. " G  /  " .. town_rules.SERVICE_SECONDS[service] .. "s  /  STRESS AND QUIRK RELIEF")
    status_rows(ui, s, function(hero) return hero.status ~= "dead" end, function(hero, y)
        member_label(ui, 55, y, hero, s)
        if hero.status == "resting" then
            ui.label(570, y, "RECOVERS IN " .. hero.available_in .. "s", ui.C.gold, 0.42, gui.PIVOT_CENTER)
        elseif hero.status == "available" and (hero.stress > 0 or hero.quirk ~= "none") then
            local command = service .. ":" .. hero.id
            if hero.quirk ~= "none" then command = command .. "|" .. hero.quirk end
            action(ui, 550, y + 2, (chapel and "PRAY" or "REST") .. "   /   " .. hero.stress .. " STRESS", command)
            ui.label(55, y - 48, "QUIRK  /  " .. string.upper(hero.quirk), ui.C.gold, 0.38, gui.PIVOT_W, 0.1)
        else
            ui.label(570, y, "NO STRESS OR QUIRK", ui.C.muted, 0.40, gui.PIVOT_CENTER)
        end
    end)
end

local function screen_hotel(s, ui)
    page(ui, "HOTEL", "Rest applies banked expedition experience and relieves stress.")
    service_note(ui, "NO FEE  /  " .. town_rules.SERVICE_SECONDS.hotel .. "s  /  RECOVERS XP AND STRESS")
    status_rows(ui, s, function(hero) return hero.status ~= "dead" end, function(hero, y)
        member_label(ui, 55, y, hero, s)
        if hero.status == "available" and (hero.banked_xp > 0 or hero.stress > 0) then
            action(ui, 550, y + 4, "REST  /  " .. hero.banked_xp .. " XP", "hotel:rest:" .. hero.id)
        elseif hero.status == "resting" then
            ui.label(570, y, "RECOVERS IN " .. hero.available_in .. "s", ui.C.gold, 0.42, gui.PIVOT_CENTER)
        else
            ui.label(570, y, "NO REST REQUIRED", ui.C.muted, 0.40, gui.PIVOT_CENTER)
        end
    end)
end

local function screen_hall(s, ui)
    page(ui, "TOWN HALL", "Your depth quota sets the town's authorized roster size.")
    ui.label(360, 865, "RANK  " .. tostring(s.town_rank) .. "     /     DEPTH " .. tostring(s.town_depth), ui.C.gold, 0.74, gui.PIVOT_CENTER)
    ui.label(360, 818, "ROSTER QUOTA  " .. tostring(s.roster or "0") .. " / " .. tostring(s.town_capacity), ui.C.text, 0.58, gui.PIVOT_CENTER)
    ui.label(360, 770, "NEXT RANK  " .. tostring(s.town_next_rank) .. "  /  DEPTH " .. tostring(s.town_next_depth), ui.C.muted, 0.46, gui.PIVOT_CENTER)
    ui.label(360, 700, "TOWN HALL LEVEL  " .. tostring(s.town_hall_level), ui.C.gold, 0.55, gui.PIVOT_CENTER)
    if s.town_upgrade_cost and s.town_upgrade_cost ~= "MAX" then
        action(ui, 360, 625, "EXPAND QUOTA  /  " .. s.town_upgrade_cost .. " G", "town_hall:upgrade")
    else
        ui.label(360, 625, "CURRENT RANK QUOTA IS FULL", ui.C.muted, 0.46, gui.PIVOT_CENTER)
    end
end

local function screen_guild(s, ui)
    page(ui, "GUILD", "Improve the selected adventurer's stats and trained skills.")
    service_note(ui, "TRAINING MAKES THE ADVENTURER UNAVAILABLE FOR " .. town_rules.SERVICE_SECONDS.guild .. "s")
    local id = s.selected_id
    local hero = s.characters and s.characters[id]
    if not id or not hero then
        ui.label(360, 720, "Select an available adventurer first.", ui.C.muted, 0.60, gui.PIVOT_CENTER)
        return
    end
    ui.label(55, 945, hero.name:upper() .. "  /  LV " .. hero.level, ui.C.gold, 0.58, gui.PIVOT_W)
    ui.label(55, 905, "POWER " .. hero.power .. "   /   DEFENSE " .. hero.defense .. "   /   SPEED " .. hero.speed .. "   /   MAX HP " .. hero.max_health, ui.C.text, 0.40, gui.PIVOT_W, 0.1, 620)
    local skills_for_hero = (s.town_skills_by_character or {})[id] or {}
    local y = 825
    for _, stat in ipairs({"power", "defense", "max_health"}) do
        ui.button(360, y, 560, 62, "+1 " .. string.upper(stat) .. "   /   " .. tostring(s.training or "?") .. " G", "guild:train:" .. id .. "|" .. stat)
        y = y - 78
    end
    for _, skill in ipairs(skills_for_hero) do
        ui.button(360, y, 560, 58, skill.name:upper() .. "  " .. skill.rank .. "/" .. skill.max .. "   /   " .. skill.cost .. " G", "guild:skill:" .. id .. "|" .. skill.id)
        y = y - 70
    end
end

local function screen_blacksmith(s, ui)
    page(ui, "BLACKSMITH", "Equip stored gear, trade stock, and improve worn equipment.")
    service_note(ui, "UPGRADES COST 40 G PER TIER  /  " .. town_rules.SERVICE_SECONDS.blacksmith .. "s SERVICE")
    local id = s.selected_id
    local hero = s.characters and s.characters[id]
    if hero then
        ui.label(55, 952, hero.name:upper() .. "  /  " .. tostring(hero.weapon) .. "  /  " .. tostring(hero.armor), ui.C.gold, 0.50, gui.PIVOT_W)
        ui.button(360, 892, 560, 62, "UPGRADE WEAPON  /  " .. tostring(s.town_upgrade_weapon or "40") .. " G", "blacksmith:upgrade:" .. id .. "|weapon")
        ui.button(360, 822, 560, 62, "UPGRADE ARMOR  /  " .. tostring(s.town_upgrade_armor or "40") .. " G", "blacksmith:upgrade:" .. id .. "|armor")
    end
    local row = 0
    for _, item in ipairs(s.town_items or {}) do
        if item.slot == "weapon" or item.slot == "armor" then
            local y = 720 - row * 108
            row = row + 1
            ui.label(55, y + 10, item.name:upper() .. "  /  " .. item.slot:upper() .. "  /  STOCK " .. item.owned, ui.C.text, 0.48, gui.PIVOT_W, 0.1, 365)
            if id then ui.button(550, y + 10, 220, 48, "EQUIP", "blacksmith:equip:" .. id .. "|" .. item.id) end
            ui.button(550, y - 42, 220, 46, "BUY " .. item.price .. " G", "blacksmith:buy:" .. item.id)
        end
    end
end

local function screen_wagon(s, ui)
    page(ui, "NOMAD WAGON", "Trade trinkets and artifacts with the traveling merchant.")
    local row = 0
    for _, item in ipairs(s.town_items or {}) do
        if item.slot == "trinket" or item.slot == "artifact" then
            local y = 900 - row * 108
            row = row + 1
            town_row(ui, y, item.name:upper() .. "  /  " .. item.slot:upper(), "STOCK  " .. item.owned .. "  /  PRICE " .. item.price .. " G", {
                {title="BUY", command="wagon:buy:" .. item.id},
                {title="SELL", command="wagon:sell:" .. item.id},
            })
        end
    end
    if row == 0 then ui.label(360, 700, "The wagon has no trade goods today.", ui.C.muted, 0.58, gui.PIVOT_CENTER) end
end

local function render_screen(self, s, ui)
    local id = self.screen
    if id == "town_sanitarium" then screen_sanitarium(s, ui)
    elseif id == "town_tavern" then screen_relief(s, ui, "tavern")
    elseif id == "town_chapel" then screen_relief(s, ui, "chapel")
    elseif id == "town_hotel" then screen_hotel(s, ui)
    elseif id == "town_wagon" then screen_wagon(s, ui)
    elseif id == "town_hall" then screen_hall(s, ui)
    elseif id == "town_guild" then screen_guild(s, ui)
    elseif id == "town_blacksmith" then screen_blacksmith(s, ui)
    else return false end
    return true
end

function M.render(self, s, ui)
    s.service_page = self.page
    assert(type(ui) == "table" and type(ui.label) == "function" and type(ui.button) == "function", "town GUI helpers required")
    return render_screen(self, s, ui)
end

return M
