-- Versioned, transport-independent party intent boundary.
-- This validates untrusted client messages before a future authoritative host
-- dispatches them through the party domain service. It does not implement networking.
local party_service = require "game.services.party"
local M = { VERSION = 1 }

local schemas = {
    set_ready = { keys = { ready = "boolean" } },
    vote = { keys = { dungeon_id = "string" } },
    resolve_tie = { keys = { dungeon_id = "string" } },
    leave = { keys = {} },
}

local function is_integer(value)
    return type(value) == "number" and value >= 1 and value == math.floor(value)
end

local function validate_payload(intent, payload)
    assert(type(payload) == "table", "intent payload must be a table")
    local schema = assert(schemas[intent], "unsupported party intent")
    for key in pairs(payload) do
        assert(schema.keys[key], "unexpected payload field: " .. tostring(key))
    end
    for key, expected_type in pairs(schema.keys) do
        assert(type(payload[key]) == expected_type, "invalid payload field: " .. key)
        if expected_type == "string" then
            assert(payload[key]:match("%S"), "payload field must not be blank: " .. key)
        end
    end
end

function M.new_guard(session_id)
    assert(type(session_id) == "string" and session_id:match("%S"), "session id required")
    return { session_id = session_id, last_sequence = {} }
end

function M.validate(guard, party, message)
    assert(type(guard) == "table" and type(guard.last_sequence) == "table", "protocol guard required")
    assert(type(party) == "table" and type(party.members) == "table", "party required")
    assert(type(message) == "table", "message must be a table")
    assert(message.protocol_version == M.VERSION, "unsupported party protocol version")
    assert(message.session_id == guard.session_id, "message belongs to another session")
    assert(type(message.player_id) == "string" and party.members[message.player_id], "sender is not a party member")
    assert(is_integer(message.sequence), "message sequence must be a positive integer")
    assert(message.sequence > (guard.last_sequence[message.player_id] or 0), "stale or replayed party intent")
    validate_payload(message.intent, message.payload)
    if message.intent == "resolve_tie" then
        assert(message.player_id == party.leader_id, "only the party leader can resolve a vote tie")
        assert(party.state == "tie_break", "party has no unresolved vote tie")
        local eligible = false
        for _, option in ipairs(party.tie_options or {}) do
            if option == message.payload.dungeon_id then eligible = true end
        end
        assert(eligible, "tie-break choice must be one of the tied dungeons")
    elseif message.intent == "vote" then
        assert(party.state == "ready" or party.state == "voting", "party is not ready to vote")
    elseif message.intent == "set_ready" then
        assert(party.state == "forming", "party is locked")
    elseif message.intent == "leave" then
        assert(party.members[message.player_id], "player is not in party")
    end
    guard.last_sequence[message.player_id] = message.sequence
    return true
end

function M.apply(guard, party, message)
    M.validate(guard, party, message)
    local payload = message.payload
    if message.intent == "set_ready" then
        return party_service.set_ready(party, message.player_id, payload.ready)
    elseif message.intent == "vote" then
        return party_service.vote(party, message.player_id, payload.dungeon_id)
    elseif message.intent == "resolve_tie" then
        return party_service.resolve_tie(party, message.player_id, payload.dungeon_id)
    elseif message.intent == "leave" then
        return party_service.leave(party, message.player_id)
    end
    error("unsupported party intent")
end

return M
