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
- game/domain/classes.lua: data-driven Knight, Rogue, and Cleric definitions, including distinct once-per-encounter abilities.
- game/domain/character.lua: character creation with persistent traits, availability, damage, experience progression, persistent Wounded injury, and paid injury recovery.
- game/domain/traits.lua: data-driven character trait definitions and stat modifiers.
- game/domain/items.lua: initial item definitions and equipment bonuses.
- game/domain/dungeons.lua: handcrafted Catacombs and Drowned Chapel room graphs, Grave Watcher, Bone Archer, Cell Warden, Bell Keeper, and Drowned Prior encounters, telegraphed Ossuary shelf hazard, defeat-enemy, collect-item, discover-room, interact, and rescue objectives, provisional rewards, and the Catacombs key-gated sanctum door.
- game/domain/combat.lua: combat turn resolver with telegraphed enemy intent sequences (including Sapping Blow), player Guard, enemy Brace, Bleeding/Poison/Weakened status effects, class abilities (Knight Shield Bash, Rogue Precision Strike, Cleric Restorative Prayer), equipment defense, and damage mitigation; turn-based pacing remains provisional.
- game/services/profile.lua: profile, roster capacity, naming, equipment transfer, deployment, character history, extraction/retreat/death, detailed last-stand memorial snapshots (trait, final stats/health, equipment, injuries, room, and enemy), and validation.
- game/services/memorial.lua: defensive queries for memorial entries, individual records, and character history.
- game/services/recruitment.lua: persistent class-based candidate pools with deterministic trait assignments, candidate recruitment costs, and replacement recruitment.
- game/services/party.lua: four-player cap, creator-led membership order, readiness, top-vote tie resolution by the leader, leadership transfer on departure, and readiness/vote reset after membership changes. These are local prototype rules, not online authority.
- game/services/hub.lua: available-character selection, a derived UI-facing workflow snapshot (recruitment/roster/prepared/expedition), paid stat training with Training Hall discounts, persistent Training Hall/Blacksmith/Infirmary/Recruitment Hall upgrades, discounted item purchases and injury treatment, and replay-safe economy operations.
- game/services/expedition.lua: room navigation, one-time discovery/loot, key-gated doors, telegraphed hazard inspection/resolution and pending hazard status transfer, defeat-enemy, loot-triggered collect-item, room-discovery, and one-time room-interaction objective completion, extraction-gated objective rewards, retreat, permadeath resolution, and operation-keyed outcomes.
- game/services/solo_run.lua: application-level encounter integration, equipment bonuses, class ability use, encounter-gated navigation/looting, room discovery objectives, Bleeding/Poison/Weakened application and cleansing, consumable use, hazard disarm/trigger resolution, combat rewards, and automatic death commitment.
- tests/lua/test_vertical_slice.lua: full application-level solo acceptance run from recruitment through Catacombs extraction, injury treatment, persistence, and reload.
- scripts/combat_balance.lua: deterministic combat simulation across all three Catacombs encounters, classes, equipment loadouts, starting health, supplies, Bleeding/cleansing, and a guard-response strategy.
- game/services/application.lua: hub operations, solo expedition lifecycle, UI-facing hub workflow snapshot, save-on-mutation, active-run restoration, and in-memory rollback on reported save failure.
- game/services/dev_controls.lua: temporary keyboard-driven debug command adapter for a complete non-visual solo playthrough, including class abilities; production presentation will replace this adapter.
- game/services/save_migrations.lua: explicit version 1 to version 18 profile, active-expedition, recruitment-candidate, character-history, memorial, hazard-state, and discovery-objective migration.
- game/services/save_service.lua: validated save/load, previous-good backup, and explicit primary/backup recovery.
- platform/defold_save.lua: primary and backup sys.save/sys.load adapter.
- tests/lua/test_gameplay.lua, tests/lua/test_solo_run.lua, tests/lua/test_application.lua, tests/lua/test_save_recovery.lua, tests/lua/test_recruitment.lua, tests/lua/test_memorial.lua, tests/lua/test_hub.lua, tests/lua/test_debug_flow.lua, and tests/lua/test_balance.lua: Lua 5.1 regression, integration, and balance tests.

The Catacombs and combat values are prototype fixtures, not final balance. Turn-based pacing remains provisional. This is a systems prototype; presentation and online authority are not yet implemented.

## 4. Persistence
The profile has a schema version and stable character and expedition identifiers. The application service persists each successful operation and stores the active expedition inside the profile so a browser reload can resume it. A save failure rolls the in-memory profile back to its pre-operation snapshot.

Schema versions 1 through 18 migrate forward, including objective/door progress, recruitment state, character/memorial histories, hazard state, discovery-objective progress, the economy transaction ledger, facility upgrades, and character injury state, character traits, and active-expedition objective additions. A validated previous-good backup supports primary-save recovery; if both copies are invalid, loading fails explicitly rather than silently resetting the roster. Backup/restore and migration still need browser-level QA before release. A client-side save is acceptable for solo prototyping but is never authoritative for online characters.

## 5. Multiplayer trust boundaries
The party module currently models local party rules only. It does not provide matchmaking, transport, authentication, or security. For online play, a trusted service must own player and character ownership, party membership/readiness/voting, session state, combat outcomes, death, extraction, loot, and persistent profile updates.

Clients send intents, not authoritative outcomes. Use a versioned protocol and test duplicate delivery, replay, stale state, disconnects, and reconnects before online release. Keep the backend small and understandable.

## 6. Testing strategy
- Pure Lua 5.1 tests for domain invariants and service behavior.
- Defold Bob HTML5 compile/package job.
- Deterministic dungeon/combat fixtures for solo integration.
- Combat balance sweep with survival/death coverage across both encounters and the initial class/equipment/supply matrix.
- Save/load/resume tests with an isolated adapter.
- Browser integration tests after presentation wiring exists.
- Authoritative multiplayer integration tests before online release.

High-risk invariants: dead characters cannot be deployed; characters cannot be deployed twice; outcomes cannot be committed twice; rewards cannot be duplicated; clients cannot grant items or experience; a character cannot belong to two active expeditions; stale sessions cannot overwrite newer state.


Economy mutations may carry a caller-generated operation ID. The profile ledger stores the operation kind, request parameters, and result. Replaying the same ID and request returns the original result without applying a second purchase or training increment; reusing an ID for a different request is rejected. Callers that need retry safety must supply stable IDs.


Combat status effects and once-per-encounter ability usage are stored on the active encounter and therefore resume with the expedition save. Bleeding and Poison tick at the start of the player's action; their distinct durations are explicit encounter data. Bandages clear Bleeding, while Antidotes clear Poison, and using either combat consumable yields the turn to the enemy.
