local M = {}
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
function M.list(profile) return copy(profile.memorial) end
function M.find(profile, character_id)
    for _, record in ipairs(profile.memorial) do
        if record.id == character_id then return copy(record) end
    end
    return nil
end
function M.history(profile, character_id)
    for _, entry in ipairs(profile.roster) do
        if entry.id == character_id then return copy(entry.history or {}) end
    end
    return nil
end
return M
