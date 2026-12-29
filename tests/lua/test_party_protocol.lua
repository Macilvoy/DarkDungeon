package.path = "./?.lua;./?/init.lua;" .. package.path
local party = require "game.services.party"
local protocol = require "game.services.party_protocol"
local function test(name, callback)
    local ok, err = pcall(callback)
    if not ok then error(name .. ": " .. tostring(err)) end
    print("PASS " .. name)
end
local function message(session, player, sequence, intent, payload)
    return { protocol_version = protocol.VERSION, session_id = session, player_id = player,
        sequence = sequence, intent = intent, payload = payload or {} }
end

test("versioned party intents apply readiness and voting", function()
    local group = party.new("host")
    party.join(group, "guest")
    local guard = protocol.new_guard("session-1")
    assert(protocol.apply(guard, group, message("session-1", "host", 1, "set_ready", { ready = true })) == false)
    assert(protocol.apply(guard, group, message("session-1", "guest", 1, "set_ready", { ready = true })) == true)
    assert(protocol.apply(guard, group, message("session-1", "host", 2, "vote", { dungeon_id = "catacombs" })) == nil)
    local selected, state = protocol.apply(guard, group, message("session-1", "guest", 2, "vote", { dungeon_id = "catacombs" }))
    assert(selected == "catacombs" and state == "selected")
end)

test("protocol rejects wrong versions, sessions, non-members and malformed payloads", function()
    local group, guard = party.new("host"), protocol.new_guard("session-2")
    local wrong_version = message("session-2", "host", 1, "leave")
    wrong_version.protocol_version = 99
    assert(not pcall(protocol.validate, guard, group, wrong_version))
    assert(not pcall(protocol.validate, guard, group, message("other", "host", 1, "leave")))
    assert(not pcall(protocol.validate, guard, group, message("session-2", "stranger", 1, "leave")))
    assert(not pcall(protocol.validate, guard, group, message("session-2", "host", 1, "set_ready", { ready = "yes" })))
    assert(not pcall(protocol.validate, guard, group, message("session-2", "host", 1, "leave", { leader = true })))
    assert(guard.last_sequence.host == nil, "rejected messages must not consume sequence numbers")
end)

test("protocol rejects replayed and out-of-order intents per sender", function()
    local group, guard = party.new("host"), protocol.new_guard("session-3")
    local first = message("session-3", "host", 2, "set_ready", { ready = true })
    assert(protocol.validate(guard, group, first))
    assert(not pcall(protocol.validate, guard, group, first))
    assert(not pcall(protocol.validate, guard, group, message("session-3", "host", 1, "set_ready", { ready = false })))
    assert(protocol.validate(guard, group, message("session-3", "host", 3, "set_ready", { ready = false })))
end)

test("only leader can resolve a valid vote tie through protocol", function()
    local group = party.new("host")
    party.join(group, "guest")
    party.set_ready(group, "host", true)
    party.set_ready(group, "guest", true)
    party.vote(group, "host", "catacombs")
    local _, state = party.vote(group, "guest", "drowned_chapel")
    assert(state == "tie_break")
    local guard = protocol.new_guard("session-4")
    assert(not pcall(protocol.apply, guard, group, message("session-4", "guest", 1, "resolve_tie", { dungeon_id = "catacombs" })))
    assert(protocol.apply(guard, group, message("session-4", "host", 1, "resolve_tie", { dungeon_id = "catacombs" })) == "catacombs")
end)

test("invalid tie choices and intents in the wrong party state are rejected", function()
    local group, guard = party.new("host"), protocol.new_guard("session-5")
    assert(not pcall(protocol.validate, guard, group, message("session-5", "host", 1, "vote", { dungeon_id = "catacombs" })))
    assert(not pcall(protocol.validate, guard, group, message("session-5", "host", 1, "resolve_tie", { dungeon_id = "catacombs" })))
end)
