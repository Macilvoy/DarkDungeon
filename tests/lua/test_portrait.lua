-- Headless integration test. Run from the project root with Lua 5.1.
local application = require "game.services.application"
local controls = require "game.services.dev_controls"
unpack = unpack or table.unpack
local function copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, value in pairs(v) do t[k] = copy(value) end
    return t
end
local stored, fail
local adapter = {
    load = function() return copy(stored) end,
    save = function(_, data)
        if fail then return false end
        stored = copy(data)
        return true
    end,
}
local app = application.new(adapter)
local ui, posted = {}, nil
local function noop() end
hash = function(x) return x end
local function vector(x,y,z,w) return {x=x,y=y,z=z,w=w} end
vmath = {vector3=vector, vector4=vector}
local count, peak = 0, 0
local function node(pos, size)
    count = count + 1
    peak = math.max(count, peak)
    return {pos=pos, size=size}
end
gui = {
    PIVOT_W=1, PIVOT_E=2, PIVOT_CENTER=3,
    CLIPPING_MODE_STENCIL=1,
    new_box_node=node, new_text_node=node, new_pie_node=node,
    set_texture=noop,
    set_color=function(_, color) assert(color ~= nil, "GUI node received a nil color") end,
    set_scale=noop, set_enabled=noop, set_font=noop,
    set_pivot=noop, set_text=noop, move_above=noop, set_position=noop, set_parent=noop,
    set_clipping_mode=noop, set_clipping_visible=noop, animate=noop,
    play_flipbook=noop,
    delete_node=function() count = count - 1 end,
    pick_node=function(n,x,y) return math.abs(n.pos.x-x)<n.size.x/2 and math.abs(n.pos.y-y)<n.size.y/2 end,
}
msg = {post=function(_, id, message) if id == "ui_command" then posted = message.command end end}
dofile("main/main.gui_script")
init(ui)
local function refresh(feedback)
    local status = controls.status(app)
    for i=1,#status,1200 do
        on_message(ui, "status_part", {data=status:sub(i,i+1199)})
    end
    on_message(ui, "refresh", {feedback=feedback})
    assert(ui.last_raw == status)
    for _, button in ipairs(ui.buttons) do
        local n = button.node
        assert(n.pos.x-n.size.x/2 >= 0 and n.pos.x+n.size.x/2 <= 720, "button outside horizontal viewport: " .. button.command)
        assert(n.pos.y-n.size.y/2 >= 40 and n.pos.y+n.size.y/2 <= 1248, "button outside vertical viewport: " .. button.command)
    end
    for i = 1, #ui.buttons do
        local a = ui.buttons[i].node
        for j = i + 1, #ui.buttons do
            local b = ui.buttons[j].node
            local overlap_x = math.min(a.pos.x+a.size.x/2, b.pos.x+b.size.x/2) - math.max(a.pos.x-a.size.x/2, b.pos.x-b.size.x/2)
            local overlap_y = math.min(a.pos.y+a.size.y/2, b.pos.y+b.size.y/2) - math.max(a.pos.y-a.size.y/2, b.pos.y-b.size.y/2)
            assert(overlap_x <= 0 or overlap_y <= 0,
                "overlapping buttons: " .. ui.buttons[i].command .. " / " .. ui.buttons[j].command)
        end
    end
end
local tap_corner = 0
local function tap(command)
    for _, b in ipairs(ui.buttons) do
        if b.command == command then
            posted = nil
            local n = b.node
            local corners = {{-1,-1}, {1,-1}, {-1,1}, {1,1}}
            local corner = corners[tap_corner % #corners + 1]
            tap_corner = tap_corner + 1
            local x = n.pos.x + corner[1] * (n.size.x / 2 - 1)
            local y = n.pos.y + corner[2] * (n.size.y / 2 - 1)
            assert(gui.pick_node(n, x, y), "button corner missed on one or both axes: " .. command)
            assert(on_input(ui, "touch", {pressed=true,x=x,y=y}), "touch press was not handled: " .. command)
            assert(on_input(ui, "touch", {released=true,x=x,y=y}), "touch release was not handled: " .. command)
            if posted then
                if command == "ui:name:confirm" then
                    assert(posted:match("^founder:[^|]+|MARA$"), "name confirmation should post exactly one founder command")
                else assert(posted == command) end
                refresh(controls.execute(app, posted))
            end
            return
        end
    end
    error("Missing " .. command .. " on " .. tostring(ui.screen))
end
refresh()
assert(ui.screen == "founder", "new company should open the starter carousel")
-- Exercise browser delivery across frames, including cancellation and a new stroke.
local events = {"down,600,800","move,250,800","cancel","up,200,800",
    "down,600,800","move,400,800","up,200,800","down,200,800","up,600,800"}
html5 = {run=function(code)
    assert(code == "window.takeDungeonPointer()")
    return table.remove(events,1)
end}
ui.browser_pointer = true
for i=1,9 do
    update(ui,0.3)
    assert(ui.candidate_index == ((i==7 or i==8) and 2 or 1))
end
ui.browser_pointer, html5 = false, nil
local function swipe(dx)
    assert(on_input(ui, "touch", {pressed=true,x=360,y=800}))
    assert(on_input(ui, "touch", {released=true,x=360+dx,y=800}))
    update(ui, 0.3)
end
local function show(screen_name)
    ui.screen = screen_name
    refresh()
end
swipe(-120)
assert(ui.candidate_index == 2, "left swipe should advance the starter carousel")
swipe(120)
assert(ui.candidate_index == 1, "right swipe should return to the previous starter")
tap("ui:founder_select")
assert(ui.screen == "name_entry")
ui.native_name = true
html5 = {run=function(code) if code == "window.takeDungeonName()" then return "back:" end end}
update(ui, 0.1)
html5 = nil
assert(ui.screen == "founder" and #app.profile.roster == 0)
tap("ui:founder_select")
tap("ui:name:confirm")
assert(ui.screen == "name_entry" and #app.profile.roster == 0)
tap("ui:name:key:M")
tap("ui:name:key:A")
tap("ui:name:key:R")
tap("ui:name:key:A")
tap("ui:name:delete")
tap("ui:name:key:A")
assert(ui.founder_name == "MARA", "custom keyboard should edit the founder name")
tap("ui:name:confirm")
assert(app.profile.roster[1].name == "MARA" and app.profile.selected_character_id == app.profile.roster[1].id,
    "single founder command should hire, name, and select atomically")
assert(ui.screen == "refuge", "founder confirmation should go directly to the refuge")
stored = nil
app = application.new(adapter)
ui.screen, ui.initialized = "recruitment", true
refresh()
tap("recruit_candidate:" .. app.profile.recruitment_candidates[1].id)
local id = app.profile.roster[1].id
tap("select_character:" .. id)
swipe(-120)
assert(ui.screen == "town", "swiping left from refuge should open town map")
local hotspot_count = 0
for _, button in ipairs(ui.buttons) do if button.command:match("^screen:town_") then hotspot_count = hotspot_count + 1 end end
assert(hotspot_count == 8, "town map should expose all service building hotspots")
swipe(120)
assert(ui.screen == "refuge", "swiping right from town should return to refuge")
swipe(120)
assert(ui.screen == "roster", "swiping right from refuge should open roster carousel")
swipe(-120)
assert(ui.screen == "refuge", "a single adventurer should swipe back to the refuge")
show("armory")
tap("equip:rusty_sword")
tap("equip:leather_armor")
tap("screen:refuge")
swipe(120)
tap("dossier:" .. id)
assert(ui.screen == "dossier")
tap("screen:roster")
swipe(-120)
swipe(120)
tap("dossier:" .. id)
assert(ui.last_raw:find("character=" .. id .. "|", 1, true))
assert(ui.last_raw:find("history=" .. id .. "|Equipped Rusty Sword", 1, true))
tap("rename:" .. id .. "|Mara")
assert(app.profile.roster[1].name == "Mara")
assert(ui.last_raw:match("Mara"))
assert(not pcall(controls.execute, app, "rename:" .. id .. "|1 Invalid"), "invalid dossier name should be rejected")
tap("screen:roster")
swipe(-120)
show("training")
tap("train:power")
tap("screen:refuge")
tap("ui:launch")
assert(ui.screen == "expeditions")
local first_mode
for _, option in ipairs(ui.snapshot.expedition_options) do if option.dungeon_id == "catacombs" then first_mode = option.id; break end end
assert(first_mode, "expedition selector should expose a Catacombs contract")
tap("start_mode:" .. first_mode)
assert(not pcall(application.sell_item,app,"bandage"))
assert(not pcall(application.heal,app,id))
local prompt_count = 0
for _, button in ipairs(ui.buttons) do
    if button.command == "discover" then prompt_count = prompt_count + 1 end
    assert(button.command ~= "crypt", "navigation should wait for the current event prompt")
end
assert(prompt_count == 1, "exploration should show a single concise event prompt")
if ui.screen == "expedition" then
    for _, button in ipairs(ui.buttons) do if button.command == "discover" then tap("discover"); break end end
end
local junctions = {}
for _, button in ipairs(ui.buttons) do
    if button.command == "crypt" or button.command == "ossuary" then junctions[button.command] = true end
end
assert(junctions.crypt and junctions.ossuary, "junction should offer both meaningful branches")
tap("crypt")
assert(ui.full_bleed_scene, "travel should briefly show the full-bleed passage art")
update(ui, 0.5)
assert(not ui.full_bleed_scene, "full-bleed passage art should end after travel")
tap("attack")
tap("ability")
assert(app.active_run.defeated_enemies.crypt)
tap("loot")
tap("door")
tap("sanctum")
for _, button in ipairs(ui.buttons) do if button.command == "discover" then tap("discover"); break end end
for _, button in ipairs(ui.buttons) do if button.command == "loot" then tap("loot"); break end end
tap("interact")
tap("screen:journal")
tap("screen:expedition")
tap("extract")
assert(ui.screen=="report" and ui.report.reward==40)
assert(ui.report.reward == 40 and #ui.report.loot_list > 0, "outcome should preserve reward and recovered loot")
assert(not ui.last_raw:find("SELL LOOT", 1, true), "outcome should offer a single return to the hub")
tap("screen:refuge")
swipe(-120)
tap("screen:market")
local gold = app.profile.gold
tap("sell:rusty_sword")
assert(ui.screen == "transaction" and app.profile.gold == gold)
tap("ui:cancel_offer")
assert(ui.screen == "market" and app.profile.gold == gold)
tap("sell:rusty_sword")
tap("sell:rusty_sword")
assert(app.profile.gold==gold+10 and app.profile.roster[1].equipment.weapon=="rusty_sword")
assert(not pcall(application.sell_item,app,"rusty_sword"))
assert(not pcall(application.sell_item,app,"crypt_key"))
tap("screen:refuge")
show("buildings")
tap("upgrade:infirmary")
tap("screen:refuge")
show("care")
tap("heal")
app = application.new(adapter)
assert(app.profile.roster[1].health == app.profile.roster[1].stats.max_health)
assert(app.profile.roster[1].name == "Mara", "dossier rename should survive reload")
assert(not pcall(application.heal,app,id))
tap("screen:refuge")
tap("ui:launch")
refresh(controls.execute(app, "start_chapel"))
tap("trigger")
tap("loot")
tap("screen:journal")
tap("screen:confirm")
tap("screen:expedition")
tap("screen:journal")
tap("screen:confirm")
tap("retreat")
assert(ui.report.retreat and ui.report.reward==0)
tap("screen:refuge")
show("care")
require("game.domain.character").add_injury(app.profile.roster[1],"wounded")
refresh()
gold = app.profile.gold
tap("treat")
assert(app.profile.gold == gold-27)
tap("heal")
gold = app.profile.gold
fail = true
assert(not pcall(application.sell_item,app,"bandage"))
assert(app.profile.gold==gold)
fail = false
assert(application.sell_item(app,"bandage","sale")==5)
assert(application.sell_item(app,"bandage","sale")==5)
assert(app.profile.gold == gold+5)
assert(peak < 512)
print("PASS portrait flow, peak nodes " .. peak)

-- A lethal trap sends the player to the report, then the memorial or a free hire.
tap("screen:refuge")
app.profile.roster[1].health = 1
tap("ui:launch")
refresh(controls.execute(app, "start_chapel"))
tap("trigger")
assert(ui.screen == "report" and ui.report.lost)
tap("screen:memorial")
tap("screen:refuge")
show("recruitment")
tap("screen:refuge")
show("recruitment")
gold = app.profile.gold
tap("recruit_candidate:" .. app.profile.recruitment_candidates[1].id)
assert(app.profile.gold == gold and ui.screen == "roster")
print("PASS death, memorial, empty roster navigation and emergency recruitment")

-- Render the maximum roster in an isolated application so this visual fixture cannot
-- change the save, survivor count, or emergency recruitment assertions above.
local roster_app = application.new({load=function() return nil end, save=function() return true end})
roster_app.profile.gold = 10000
for _ = 1, 8 do
    local candidates = application.recruitment_candidates(roster_app)
    local member = application.recruit_candidate(roster_app, candidates[1].id)
    if not roster_app.profile.selected_character_id then
        application.select_character(roster_app, member.id)
    end
end
app = roster_app
ui.screen = "roster"
ui.roster_index = 1
refresh()
swipe(-120)
assert(ui.roster_index == 2, "left roster swipe should move to the next adventurer")
swipe(120)
assert(ui.roster_index == 1, "right roster swipe should move to the previous adventurer")
swipe(-120)
swipe(120)
assert(#app.profile.roster == 8, "full roster fixture should contain eight living adventurers")
print("PASS full roster portrait layout and isolated fixture")
