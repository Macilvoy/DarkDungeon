# Multiplayer

## Intended flow
Support one to four players. Solo is a first-class mode. Players create or join a party, select a character, ready up and vote for a dungeon. The current local model lets the leader choose among tied options. Joining or leaving resets readiness and votes. Leadership transfers to the earliest remaining member.

## Current scope
party.lua implements local membership and voting. party_protocol.lua validates versioned intents, membership, sequence numbers and allowed payloads. These modules provide no authentication, networking or authoritative online sessions.

## Before online release
Authenticate players and validate character ownership on a trusted server. Bind sender identity to the connection. Validate dungeon IDs and actions against current session state. The server owns combat, rewards, death, extraction and persistence. Commit outcomes once, reject stale messages and handle retries. Test reconnect, disconnect, abandonment and four-player flows.

## Open decisions
Downed rescue timing, loot sharing, group extraction, disconnected character behavior, matchmaking and equipment recovery require design decisions.
