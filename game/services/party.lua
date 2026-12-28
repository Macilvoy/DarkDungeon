local M = {}
local MAX_PARTY_SIZE = 4
local function member_count(party)
    local count = 0
    for _ in pairs(party.members) do count = count + 1 end
    return count
end
function M.new(leader_id)
    assert(type(leader_id) == "string" and leader_id ~= "", "leader id required")
    return { leader_id = leader_id, members = { [leader_id] = { ready = false } }, votes = {}, state = "forming" }
end
function M.join(party, player_id)
    assert(party.state == "forming", "party is locked")
    assert(type(player_id) == "string" and player_id ~= "", "player id required")
    assert(not party.members[player_id], "player already joined")
    assert(member_count(party) < MAX_PARTY_SIZE, "party is full")
    party.members[player_id] = { ready = false }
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
    local winner, high, tied = nil, 0, false
    for dungeon, votes in pairs(totals) do
        if votes > high then winner, high, tied = dungeon, votes, false
        elseif votes == high then tied = true end
    end
    if tied then return nil, "tie" end
    party.selected_dungeon = winner
    party.state = "selected"
    return winner, "selected"
end
return M
