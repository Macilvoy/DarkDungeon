local profile_service = require "game.services.profile"
local M = {}
function M.save(adapter, profile)
    profile_service.validate(profile)
    assert(type(adapter) == "table" and type(adapter.save) == "function", "save adapter required")
    return adapter.save("dark_dungeon_profile", profile)
end
function M.load(adapter)
    assert(type(adapter) == "table" and type(adapter.load) == "function", "load adapter required")
    local profile = adapter.load("dark_dungeon_profile")
    if profile == nil then return profile_service.new() end
    profile_service.validate(profile)
    return profile
end
return M
