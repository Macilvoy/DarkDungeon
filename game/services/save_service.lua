local profile_service = require "game.services.profile"
local migrations = require "game.services.save_migrations"
local M = {}
local PROFILE_KEY = "dark_dungeon_profile"
local BACKUP_KEY = "dark_dungeon_profile_backup"
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end
local function is_missing(raw)
    -- Defold sys.load can represent a key with no stored value as an empty table.
    -- Treat only nil/empty tables as absent; non-empty invalid data must still
    -- go through normal recovery and produce an explicit error if unrecoverable.
    return raw == nil or (type(raw) == "table" and next(raw) == nil)
end
local function normalize(raw)
    local profile, changed = migrations.migrate(copy(raw))
    profile_service.validate(profile)
    return profile, changed
end
function M.save(adapter, profile)
    profile_service.validate(profile)
    assert(type(adapter) == "table" and type(adapter.save) == "function", "save adapter required")
    if type(adapter.load) == "function" and type(adapter.save_backup) == "function" then
        local loaded, previous = pcall(adapter.load, PROFILE_KEY)
        if loaded and previous ~= nil then
            local valid = pcall(normalize, previous)
            if valid then
                local backed_up, result = pcall(adapter.save_backup, BACKUP_KEY, previous)
                if not backed_up or result == false then return false end
            end
        end
    end
    return adapter.save(PROFILE_KEY, profile)
end
function M.load(adapter)
    assert(type(adapter) == "table" and type(adapter.load) == "function", "load adapter required")
    local primary_ok, raw = pcall(adapter.load, PROFILE_KEY)
    local primary_missing = primary_ok and is_missing(raw)
    local primary_error
    if primary_ok and raw ~= nil then
        local valid, profile, changed = pcall(normalize, raw)
        if valid then
            if changed then
                local saved = M.save(adapter, profile)
                assert(saved ~= false, "could not persist migrated profile")
            end
            return profile
        end
        primary_error = profile
    elseif not primary_ok then
        primary_error = raw
    end
    local backup_raw, backup_error
    if type(adapter.load_backup) == "function" then
        local backup_ok, value = pcall(adapter.load_backup, BACKUP_KEY)
        if backup_ok then backup_raw = value else backup_error = value end
    end
    if not is_missing(backup_raw) then
        local valid, profile = pcall(normalize, backup_raw)
        if valid then
            local restored = adapter.save(PROFILE_KEY, profile)
            assert(restored ~= false, "could not restore profile backup")
            return profile
        end
        backup_error = profile
    end
    if primary_missing and is_missing(backup_raw) and backup_error == nil then return profile_service.new() end
    if primary_error or backup_error then
        error("profile recovery failed; primary: " .. tostring(primary_error) .. "; backup: " .. tostring(backup_error))
    end
    return profile_service.new()
end
M.PROFILE_KEY = PROFILE_KEY
M.BACKUP_KEY = BACKUP_KEY
return M
