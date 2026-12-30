-- Small, deterministic pointer gesture state shared by browser and native input.
local M = {}

function M.new()
    return {active=false, locked=false}
end

function M.begin(state, x, y, now)
    state.active, state.locked = true, false
    state.start_x, state.start_y = x, y
    state.x, state.y = x, y
    state.start_time, state.time = now or 0, now or 0
    state.delta_x, state.delta_y = 0, 0
end

function M.move(state, x, y, now)
    if not state.active then return false end
    state.x, state.y = x, y
    state.delta_x, state.delta_y = x - state.start_x, y - state.start_y
    state.time = now or state.time
    if not state.locked and (math.abs(state.delta_x) >= 12 or math.abs(state.delta_y) >= 12) then
        state.locked = math.abs(state.delta_x) > math.abs(state.delta_y) * 1.1
    end
    return true
end

function M.finish(state, x, y, now)
    if not state.active then return nil end
    M.move(state, x, y, now)
    local elapsed = math.max(0.001, (state.time or 0) - (state.start_time or 0))
    local dx, dy = state.delta_x or 0, state.delta_y or 0
    local horizontal = math.abs(dx) >= 144 and math.abs(dx) > math.abs(dy) * 1.1
    local flick = math.abs(dx) >= 48 and math.abs(dx) / elapsed >= 800 and math.abs(dx) > math.abs(dy) * 1.1
    local result = {
        start_x=state.start_x, start_y=state.start_y, x=x, y=y,
        dx=dx, dy=dy, horizontal=horizontal or flick, flick=flick,
        locked=state.locked or horizontal or flick,
    }
    state.active, state.locked = false, false
    return result
end

function M.cancel(state)
    state.active, state.locked = false, false
end

return M
