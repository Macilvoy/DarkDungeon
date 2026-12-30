local M = {}

local function put(ui, x, y, w, h, color, z)
    return ui.box(x, y, w, h, color, z)
end

function M.panel(ui, x, y, w, h, colors)
    colors = colors or ui.C
    put(ui, x, y - 4, w, h, colors.bg, -0.01)
    put(ui, x, y, w - 8, h - 8, colors.panel, 0)
    put(ui, x, y + h / 2 - 5, w - 24, 2, colors.gold, 0.02)
    put(ui, x, y - h / 2 + 5, w - 24, 2, colors.line, 0.02)
    put(ui, x - w / 2 + 8, y, 2, h - 24, colors.line, 0.02)
    put(ui, x + w / 2 - 8, y, 2, h - 24, colors.line, 0.02)
    put(ui, x - w / 2 + 18, y + h / 2 - 5, 12, 5, colors.gold, 0.03)
    put(ui, x + w / 2 - 18, y - h / 2 + 5, 12, 5, colors.gold, 0.03)
end

function M.button(ui, x, y, w, h, title, command, tint, options)
    options = options or {}
    local colors = ui.C
    local face = tint or colors.panel_alt
    put(ui, x, y - 3, w, h, colors.bg, 0.04)
    put(ui, x, y, w - 5, h - 5, face, 0.05)
    -- Split face creates a quiet upper glow and a deeper lower edge.
    put(ui, x, y + h * 0.22, w - 12, h * 0.42,
        options.warm and vmath.vector4(0.47, 0.13, 0.13, 0.66) or vmath.vector4(0.45, 0.34, 0.21, 0.18), 0.055)
    put(ui, x - w / 2 + 7, y, 3, h - 15, options.warm and colors.danger or colors.gold, 0.06)
    put(ui, x, y + h / 2 - 5, w - 18, 2, colors.gold, 0.07)
    put(ui, x, y - h / 2 + 5, w - 22, 1, colors.line, 0.07)
    ui.label(x + 3, y - 3, title, options.disabled and colors.muted or colors.ivory,
        options.scale or 0.66, gui.PIVOT_CENTER, 0.1, w - 30)
    if command then
        local hit = put(ui, x, y, w, h, vmath.vector4(0, 0, 0, 0), 0.12)
        ui.register(hit, command)
    end
end

function M.meter(ui, x, y, w, value, maximum, tint)
    local colors = ui.C
    maximum = math.max(1, tonumber(maximum) or 1)
    local ratio = math.max(0, math.min(1, (tonumber(value) or 0) / maximum))
    put(ui, x, y, w, 9, colors.bg, 0.02)
    if ratio > 0 then put(ui, x - (w - w * ratio) / 2, y, math.max(2, w * ratio - 2), 5, tint or colors.danger, 0.03) end
end

return M
