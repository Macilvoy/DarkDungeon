# Party Intent Protocol Boundary

The local party rules remain in `game/services/party.lua`. The transport-independent
boundary in `game/services/party_protocol.lua` is the first validation layer for a
future authoritative host; it does **not** open sockets, authenticate accounts, or
make the current game multiplayer.

## Envelope

Each client intent carries:

- `protocol_version`: currently `1`.
- `session_id`: the exact party session identifier.
- `player_id`: sender identity resolved by the future authenticated transport.
- `sequence`: positive, monotonically increasing integer per sender.
- `intent`: one of `set_ready`, `vote`, `resolve_tie`, or `leave`.
- `payload`: an intent-specific table with no extra fields.

## Validation guarantees

- Rejects unsupported protocol versions and messages for another session.
- Rejects senders who are not current party members.
- Rejects malformed, stale, duplicate, or out-of-order sequence numbers.
- Validates intent payload shape and party-state preconditions.
- Restricts tie resolution to the current leader and an actually tied option.
- Advances the sender sequence only after validation succeeds.

The sequence guard is in-memory and scoped to one host session. A production multiplayer
service must bind `player_id` to authenticated connection identity, persist or safely
re-establish session state on reconnect, rate-limit traffic, and apply intents
transactionally. Client-provided identity must never be trusted on its own.
