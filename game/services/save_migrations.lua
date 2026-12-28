local M = {}
local CURRENT_VERSION = 2
function M.migrate(profile)
    assert(type(profile) == "table", "save profile must be a table")
    if profile.version == 1 then
        if profile.next_expedition_id == nil then profile.next_expedition_id = 1 end
        if profile.expedition_results == nil then profile.expedition_results = {} end
        profile.version = CURRENT_VERSION
        return profile, true
    end
    assert(profile.version == CURRENT_VERSION, "unsupported save version: " .. tostring(profile.version))
    return profile, false
end
M.CURRENT_VERSION = CURRENT_VERSION
return M
