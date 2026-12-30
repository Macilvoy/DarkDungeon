# Multiplayer

## Local browser prototype

`server/loopback.py` serves a built HTML5 bundle and the JSON API from one origin. It is a local playtest service, not an online server: it binds to `127.0.0.1` by default, keeps parties in memory, and uses client-provided player IDs without authentication. Closing the process clears every session. Do not expose it to a network.

Build the HTML5 bundle with Defold, then start the server from the repository root:

```powershell
python server/loopback.py --directory build/mobile-stage/web/DarkDungeon
```

Open `http://127.0.0.1:8765`. Use separate browser windows or profiles for clients. Invite parties show a five-digit code. The entry screen offers Invite, Join and Cancel; joining uses the currently selected adventurer, including their class and current health. Random parties auto-start a 30-second ready check when full or after five minutes. Invite hosts start the ready check. If an invite ready check expires, its lobby reopens. If a random ready check expires, matchmaking restarts with the current roster and another wait of up to five minutes begins.

## API

All endpoints use JSON. The Defold adapter is `game/services/loopback_party.lua`.

- `POST /api/party`: `{mode:"invite"|"random", player_id, name, character_id, max_health}`
- `POST /api/join`: `{code, player_id, name, character_id, max_health}`
- `POST /api/action`: `{party_id, player_id, action, ...}`
- `GET /api/state?party_id=CODE&player_id=ID`

Actions are `start_ready`, `ready`, `vote`, `advance`, `decision`, `attack`, `guard`, `ability`, `extract`, `retreat`, and `leave`. The returned `party` snapshot is the shared source of lobby, vote, dungeon, tile, combat turn, event log, and terminal state. The server validates membership, phase, vote choices, active turn, and exit reachability. Dungeon ties currently resolve deterministically to the first listed option.

The expedition is a small shared prototype route with one junction, one optional loot choice, one Grave Watcher encounter, and a reachable exit. Entering each new tile assigns the next living member, and any combat on that tile starts with that member. Tile movement and combat actions rotate among living members. A tile can raise one short decision or encounter event; tapping blank space advances when it is the local player's turn. Combat's enemy intent is visible and the enemy turn resolves after each player action. Unguarded actions take the telegraphed damage. Fallen players spectate while surviving party members continue; total party failure, retreat between encounters, and extraction produce server-owned per-player outcome records. Catacombs uses a boss exit gate that opens after the Grave Watcher falls. Drowned Chapel uses a task gate; the cache itself is optional, so leaving its coffer does not seal the only exit. Class abilities have distinct Knight, Rogue and Cleric effects. Defeating the Grave Watcher grants one loot token to each living party member. Death records are exposed immediately, so leaving during a continuing expedition still commits a fallen adventurer's result. Gate rewards (0/10/25 gold for normal/task/boss) are provisional. The current pair of dungeon fixtures exercises task and boss gates; the normal gate remains the default for a dungeon without a special requirement.

The Defold GUI sends the server-produced `player_results` record to bootstrap as `party_commit_result`. Bootstrap binds each local character before play and commits only the matching server record through `application.commit_party_result`; failed commits remain eligible for retry until acknowledged. The client does not submit outcome or reward fields.

## Tests

Run the local authority suite with:

```powershell
python -m unittest discover -s tests/python -v
```

Lua party membership and intent validation remain in `game/services/party.lua` and `game/services/party_protocol.lua`. The application boundary persists extracted, retreated, or dead per-character results once per stable operation ID. Server sessions remain in memory, so a restart produces an explicit missing-session response and releases the matching local binding.

## Online release work

Before online release, replace loopback IDs with authenticated connections, persist sessions, and define reconnect and abandonment policy. Add transport failure tests and end-to-end tests with four browser clients.
## Local matchmaking recovery

Random matchmaking accepts a retry from the same player without adding a second seat. When the 30-second check expires, only ready players stay queued. The first remaining player becomes leader. An empty group closes. A timed-out client receives `ready_expired` for the matching party and releases its local binding. Connection failures leave the binding intact. Invite lobbies retain their members on timeout. Leaving during voting removes that vote and rechecks the remaining votes.

