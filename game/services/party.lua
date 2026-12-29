local M = {}
local MAX_PARTY_SIZE = 4
local function member_count(party)
    local count = 0
    for _ in pairs(party.members) do count = count + 1 end
    return count
end
local function reset_vote_state(party)
    party.state = "forming"
    party.votes = {}
    party.tie_options = nil
    party.selected_dungeon = nil
    party.tie_resolved_by = nil
    for _, member in pairs(party.members) do member.ready = false end
end
function M.new(leader_id)
    assert(type(leader_id) == "string" and leader_id ~= "", "leader id required")
    return {
        leader_id = leader_id, members = { [leader_id] = { ready = false } },
        member_order = { leader_id }, votes = {}, state = "forming",
    }
end
function M.join(party, player_id)
    assert(party.state == "forming", "party is locked")
    assert(type(player_id) == "string" and player_id ~= "", "player id required")
    assert(not party.members[player_id], "player already joined")
    assert(member_count(party) < MAX_PARTY_SIZE, "party is full")
    party.members[player_id] = { ready = false }
    party.member_order = party.member_order or { party.leader_id }
    table.insert(party.member_order, player_id)
end
function M.leave(party, player_id)
    assert(party.members[player_id], "player is not in party")
    party.members[player_id] = nil
    party.votes[player_id] = nil
    local order = party.member_order or { party.leader_id }
    for index, id in ipairs(order) do
        if id == player_id then table.remove(order, index); break end
    end
    party.member_order = order
    if #order == 0 then
        party.leader_id = nil
        party.state = "disbanded"
        party.votes = {}
        party.tie_options = nil
        party.selected_dungeon = nil
        return nil, party.state
    end
    if party.leader_id == player_id then party.leader_id = order[1] end
    reset_vote_state(party)
    return party.leader_id, party.state
end
function M.set_ready(party, player_id, ready)
    assert(party.members[player_id], "player is not in party")
    assert(party.state == "forming", "party is locked")
    party.members[player_id].ready = ready == true
    for _, member in pairs(party.members) do if not member.ready then return false end end
    party.state = "ready"
    return true
end
function M.vote(party, player_id, dungeon_id)
    assert(party.state == "ready" or party.state == "voting", "party is not ready to vote")
    assert(party.members[player_id], "player is not in party")
    assert(type(dungeon_id) == "string" and dungeon_id ~= "", "dungeon id required")
    party.state = "voting"
    party.votes[player_id] = dungeon_id
    local totals, count = {}, 0
    for _, vote in pairs(party.votes) do totals[vote] = (totals[vote] or 0) + 1; count = count + 1 end
    if count < member_count(party) then return nil, "pending" end
    local winner, high = nil, 0
    for dungeon, votes in pairs(totals) do
        if votes > high then winner, high = dungeon, votes end
    end
    local tied_options = {}
    for dungeon, votes in pairs(totals) do
        if votes == high then table.insert(tied_options, dungeon) end
    end
    if #tied_options > 1 then
        table.sort(tied_options)
        party.tie_options = tied_options
        party.state = "tie_break"
        return nil, "tie_break"
    end
    party.selected_dungeon = winner
    party.state = "selected"
    return winner, "selected"
end
function M.resolve_tie(party, player_id, dungeon_id)
    assert(party.state == "tie_break", "party has no unresolved vote tie")
    assert(player_id == party.leader_id, "only the party leader can resolve a vote tie")
    local eligible = false
    for _, option in ipairs(party.tie_options or {}) do
        if option == dungeon_id then eligible = true; break end
    end
    assert(eligible, "tie-break choice must be one of the tied dungeons")
    party.selected_dungeon = dungeon_id
    party.tie_resolved_by = player_id
    party.state = "selected"
    return dungeon_id, "selected"
end
return M
