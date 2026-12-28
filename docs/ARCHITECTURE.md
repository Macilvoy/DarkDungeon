# Technical Architecture

**Status:** Systems-first implementation.  
**Engine:** Defold.  
**First platform:** Browser.  
**Later platform:** Native mobile.

## 1. Architecture goals
- Implement and test gameplay rules before visual presentation.
- Prove a complete solo expedition before online matchmaking.
- Preserve a clean path to 1–4 player online sessions.
- Keep gameplay rules independent of rendering, platform persistence, and networking.
- Make character death, loot, extraction, and progression reliable and idempotent.
- Keep the technical footprint proportionate to a small indie game.

## 2. Runtime layers

### Domain layer (plain Lua)
Owns deterministic rules and data: character creation, class definitions, stats, progression, items, inventory, equipment, recruitment, roster, hub economy, dungeon topology, interactions, objectives, encounters, combat, status effects, expedition outcomes, and party readiness/voting.

Domain modules must not depend on Defold APIs, GUI nodes, object URLs, browser APIs, or network clients. Prefer explicit arguments and return values.

### Application/session layer
Coordinates the current profile, selected character, hub workflow, expedition lifecycle, party/session lifecycle, save boundaries, and online/offline mode. It translates player intents into domain operations and passes validated state to presentation.

### Platform adapters
Isolate local persistence, browser lifecycle, mobile lifecycle, input, networking, clocks, and randomness. The current local adapter uses Defold sys.save/sys.load; domain and save-service logic accept an adapter interface for tests.

### Presentation layer (deferred)
Will own hub screens, exploration view, combat encounter view, transitions, HUD, animation, and audio/visual feedback. It must display domain state rather than independently grant rewards or decide death/extraction outcomes. Visual implementation is intentionally postponed until the systems phases are complete.

## 3. Current implementation
- game/domain/classes.lua: initial data-driven class definitions.
- game/domain/character.lua: character creation, availability, damage, and experience progression.
- game/domain/items.lua: initial item definitions.\n- game/domain/dungeons.lua: initial Catacombs room graph and enemy seed data.\n- game/domain/combat.lua: small turn-state combat resolver; turn-based pacing remains provisional.
- game/services/profile.lua: profile, recruitment, naming, equipment transfer, deployment, extraction/retreat/death, memorial, and validation.
- game/services/party.lua: four-player cap, readiness, and dungeon voting. A tied vote remains unresolved; no tie rule has been invented.\n- game/services/hub.lua: available-character selection, paid stat training, and fixed-price item purchases.\n- game/services/expedition.lua: room navigation, one-time discovery/loot, exit-gated extraction, retreat, permadeath resolution, and operation-keyed outcomes.
- game/services/save_service.lua: version-checked profile persistence boundary.
- platform/defold_save.lua: Defold sys.save/sys.load adapter.
- tests/lua/test_gameplay.lua: Lua 5.1 regression tests, run by CI.

This is still an early systems prototype, not a complete game loop. The dungeon graph, combat resolver, and hub economy are deliberately small test fixtures. Objective progression, richer enemy logic, consumable effects, complete application wiring, and online-authority services remain planned.

## 4. Persistence
The prototype profile has a schema version and stable character IDs. The persistence service validates the profile before saving and after loading. The adapter is replaceable for tests and future platforms.

Before release, add explicit schema migrations, corruption recovery, backup/restore, and idempotent outcome records. A client-side save is acceptable for solo prototyping but is never authoritative for online characters.

## 5. Multiplayer trust boundaries
The party module currently models local party rules only. It does not provide matchmaking, transport, authentication, or security. For online play, a trusted service must own player and character ownership, party membership/readiness/voting, session state, combat outcomes, death, extraction, loot, and persistent profile updates.

Clients send intents, not authoritative outcomes. Use a versioned protocol and test duplicate delivery, replay, stale state, disconnects, and reconnects before online release. Keep the backend small and understandable.

## 6. Testing strategy
- Pure Lua 5.1 tests for domain invariants and service behavior.
- Defold Bob HTML5 compile/package job.
- Add deterministic dungeon/combat fixtures as those modules arrive.
- Add browser integration tests after application/presentation wiring exists.
- Add authoritative multiplayer integration tests before online release.

High-risk invariants: dead characters cannot be deployed; characters cannot be deployed twice; outcomes cannot be committed twice; rewards cannot be duplicated; clients cannot grant items or experience; a character cannot belong to two active expeditions; stale sessions cannot overwrite newer state.
