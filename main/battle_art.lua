-- Pixel bounds on the transparent sheet, measured from its top left.
local M = {}
local heroes = {
    knight = { 12, 0, 401, 576 },
    rogue = { 464, 10, 316, 567 },
    cleric = { 849, 0, 386, 577 },
}
local watcher = { 15, 578, 395, 671 }
local priest = { 822, 581, 411, 670 }
local enemies = { ossuary = { 441, 591, 367, 659 }, choir = priest, sanctuary = priest }

local function actor(self, bounds, x, floor, height, offset)
    local left, top, width, h = bounds[1], bounds[2], bounds[3], bounds[4]
    local scale = height / h
    local mask = gui.new_box_node(vmath.vector3(x + offset, floor + height / 2, 0),
        vmath.vector3(width * scale, height, 0))
    gui.set_clipping_mode(mask, gui.CLIPPING_MODE_STENCIL)
    gui.set_clipping_visible(mask, false)
    local image = gui.new_box_node(vmath.vector3((627 - left - width / 2) * scale,
        (top + h / 2 - 627) * scale, 0), vmath.vector3(1254 * scale, 1254 * scale, 0))
    gui.set_texture(image, "battle")
    gui.play_flipbook(image, "battle")
    gui.set_parent(image, mask)
    table.insert(self.screen_nodes, mask)
    gui.animate(mask, "position.x", x, gui.EASING_OUTQUAD, 0.22)
end

function M.draw(self, class_id, room, hero_x, hero_floor, enemy_x, enemy_floor)
    actor(self, enemies[room] or watcher, enemy_x, enemy_floor, 343, 12)
    actor(self, heroes[class_id] or heroes.knight, hero_x, hero_floor, 426, -20)
end

return M
