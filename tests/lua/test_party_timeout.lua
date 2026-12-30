local transport = require "game.services.loopback_party"
local party = require "game.services.party_gui"
local owner = {party_id="13579", party_player_id="p1", party_character_id="hero", screen="party"}
local posted, response
msg = {post=function(_, command, payload)
    assert(command == "party_unbind" and payload.party_id == "13579" and payload.player_id == "p1")
    posted = (posted or 0) + 1
end}
transport.request = function(client, _, _, _, callback) callback(client, response) end
for _, failure in ipairs({
    {error="network timeout"},
    {error="ready_expired", party_id="99999"},
}) do
    response = failure
    party.update(owner, 1, {})
    assert(not posted and owner.party_id == "13579")
end
response = {error="ready_expired", party_id="13579"}
party.update(owner, 1, {})
party.update(owner, 1, {})
assert(posted == 1 and owner.screen == "refuge" and not owner.party_id and not owner.party_character_id)
