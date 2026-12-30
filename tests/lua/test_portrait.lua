-- Headless integration test. Run from the project root with Lua 5.1.
local application = require "game.services.application"
local controls = require "game.services.dev_controls"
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
    new_box_node=node, new_text_node=node, new_pie_node=node,
    set_texture=noop, set_color=noop, set_scale=noop, set_enabled=noop, set_font=noop,
    set_pivot=noop, set_text=noop, move_above=noop, set_position=noop, animate=noop,
    cancel_animation=noop, play_flipbook=noop,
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
        assert(n.pos.y-n.size.y/2 >= 190 and n.pos.y+n.size.y/2 < 1168, button.command)
    end
end
local function tap(command)
    for _, b in ipairs(ui.buttons) do
        if b.command == command then
            posted = nil
            assert(on_input(ui, "touch", {pressed=true,x=b.node.pos.x,y=b.node.pos.y}))
            if posted then
                assert(posted == command)
                refresh(controls.execute(app, posted))
            end
            return
        end
    end
    error("Missing " .. command .. " on " .. tostring(ui.screen))
end
refresh()
tap("screen:refuge")
assert(ui.screen == "refuge")
tap("screen:recruitment")
tap("recruit_candidate:" .. app.profile.recruitment_candidates[1].id)
local id = app.profile.roster[1].id
tap("select_character:" .. id)
tap("screen:armory")
tap("equip:rusty_sword")
tap("equip:leather_armor")
tap("screen:refuge")
tap("screen:training")
tap("train:power")
tap("screen:refuge")
tap("screen:expeditions")
tap("start")
assert(not pcall(application.sell_item,app,"bandage"))
assert(not pcall(application.heal,app,id))
tap("crypt")
tap("attack")
tap("ability")
assert(app.active_run.defeated_enemies.crypt)
tap("loot")
tap("door")
tap("sanctum")
tap("interact")
tap("loot")
tap("screen:journal")
tap("screen:expedition")
tap("extract")
assert(ui.screen=="report" and ui.report.reward==40)
tap("screen:market")
local gold = app.profile.gold
tap("sell:rusty_sword")
assert(app.profile.gold==gold+10 and app.profile.roster[1].equipment.weapon=="rusty_sword")
assert(not pcall(application.sell_item,app,"rusty_sword"))
assert(not pcall(application.sell_item,app,"crypt_key"))
tap("screen:refuge")
tap("screen:buildings")
tap("upgrade:infirmary")
tap("screen:refuge")
tap("screen:care")
tap("heal")
app = application.new(adapter)
assert(app.profile.roster[1].health == app.profile.roster[1].stats.max_health)
assert(not pcall(application.heal,app,id))
tap("screen:refuge")
tap("screen:expeditions")
tap("start_chapel")
tap("trigger")
tap("loot")
tap("screen:journal")
tap("screen:confirm")
tap("screen:expedition")
tap("screen:journal")
tap("screen:confirm")
tap("retreat")
assert(ui.report.retreat and ui.report.reward==0)
tap("screen:care")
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
tap("screen:expeditions")
tap("start_chapel")
tap("trigger")
assert(ui.screen == "report" and ui.report.lost)
tap("screen:memorial")
tap("screen:refuge")
tap("screen:recruitment")
tap("screen:refuge")
tap("screen:recruitment")
gold = app.profile.gold
tap("recruit_candidate:" .. app.profile.recruitment_candidates[1].id)
assert(app.profile.gold == gold and ui.screen == "roster")
print("PASS death, memorial, empty roster navigation and emergency recruitment")
