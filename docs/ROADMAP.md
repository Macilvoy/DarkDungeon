# Development Roadmap

**Status:** Systems-first production plan. Visual and audio production is deliberately deferred until gameplay systems are implemented and validated.

## Guiding strategy
Build the rules and complete gameplay loop before investing in presentation. Keep domain rules in plain Lua modules that can be tested without launching Defold. Use the Defold build as a compile/package gate. A compiling project is not a completed playable game.

## Phase 0 — Project foundation
- [x] Create repository documentation and design baseline.
- [x] Add minimal Defold bootstrap project.
- [x] Open project successfully in Defold on Windows.
- [x] Add automated HTML5 Defold build.
- [ ] Record tested editor/engine version and verify a local HTML5 browser launch.

## Phase 1 — Character, roster, and persistence
- [x] Data-driven initial class definitions (Knight, Rogue, Cleric; initial scope only).
- [x] Persistent character identity, naming, and recruitment service.
- [x] Roster lifecycle and deployment guards.
- [x] Equipment definitions, inventory counts, and equip/unequip transfer.
- [x] Experience and basic level progression.
- [x] Permanent death, character history, and detailed last-stand memorial records (trait, final stats/health, equipment, injuries, dungeon, room, and enemy context).
- [x] Versioned profile shape and persistence adapter boundary.
- [x] Pure Lua regression tests wired into CI.
- [x] Version 1 to version 18 save migration covering economy transactions, facilities, active expedition state, recruitment, character history, memorials, hazards, objectives, traits, injuries, and defeated-room state.
- [x] Primary/backup save recovery with explicit failure when both copies are invalid.
- [x] Persistent character traits with data-driven stat modifiers and deterministic recruitment assignment.
- [ ] Full progression balance.
- [x] Persistent Wounded injury from surviving an expedition at critical health, with paid hub treatment and version 11-to-12 migration.
- [x] Distinct Knight, Rogue, and Cleric combat abilities with once-per-encounter limits and save/resume support.

**Exit criteria:** recruitment, naming, equipment, progression, save/load, and irreversible death are covered by repeatable tests.

## Phase 2 — Hub and economy systems
- [x] Derived hub workflow state snapshot (recruitment, roster, prepared, expedition) and UI-facing action capabilities.
- [x] Selected-character availability reflected in the hub workflow snapshot.
- [x] Training actions and costs.
- [x] Item storage and fixed-price item purchases.
- [x] Consumable use and equipment-derived combat bonuses.
- [x] Persistent recruitment candidate generation, first-hire/later-hire costs, and eight-living-adventurer roster limit (provisional values).
- [x] Character expedition history, detailed memorial records, and defensive memorial/history queries.
- [x] Persistent Training Hall, Blacksmith, Infirmary, and Recruitment Hall upgrades with capped levels and training, purchase, treatment, and recruitment discounts (provisional prices/discounts).
- [x] Economy transaction ledger with stable operation IDs, replay-safe purchases/training/facility upgrades, and conflicting-ID rejection.

## Phase 3 — Dungeon and solo expedition systems
- [x] Initial data-driven Catacombs rooms and connections.
- [x] Data-driven primary objective and extraction-gated objective reward for the Catacombs fixture.
- [x] Optional Ossuary side branch with a Bone Archer encounter and iron-sword loot.
- [x] Additional objective type: recover a named item from an optional branch, with reward granted only after extraction.
- [x] Additional objective type: discover an optional room, with progress persisted and reward granted only after extraction.
- [x] One-time room interaction objective with extraction-gated reward (Whispering Reliquary in the Sanctum).
- [x] Optional prisoner rescue interaction with extraction-gated reward and active-save migration support.
- [x] Cell Warden encounter guarding the Forgotten Cells rescue branch, with its own defeat objective and extraction reward.
- [x] Second handcrafted dungeon, the Drowned Chapel, with a Bell Keeper, Drowned Prior boss, discovery reward, and bell-silencing objective.
- [ ] Further dungeon content and additional objective types (survive, boss, etc.).
- [x] Room navigation and one-time discovery state.
- [x] Initial enemy definition and encounter turn state.
- [x] Basic player/enemy attack resolution; turn-based pacing remains provisional.
- [x] Data-driven enemy intent telegraphs and a Guard action that reduces the next incoming hit.
- [x] Integrated solo encounter flow, encounter-gated movement/looting, and combat rewards.
- [x] Consumable use during expeditions; combat consumables consume the player's action.
- [x] Room loot, retreat, and exit-gated extraction.
- [x] Operation-keyed expedition outcome application and unique expedition identifiers.
- [x] Data-driven locked sanctum door, quest key, key consumption, and persisted unlock state.
- [x] Telegraphed Ossuary shelf hazard with disarm-kit or damage resolution and persisted state.
- [x] Poison Needle Latch hazard that transfers a pending Poison status into the next encounter, including save/reload support.
- [ ] Additional trap types and environmental events.
- [x] Richer enemy behavior: Bone Archer can telegraph a Brace that sacrifices its attack to halve the next player hit.
- [x] Bleeding and poison status effects with distinct durations, telegraphed enemy attacks, and dedicated cleansing consumables.
- [x] Bone Archer Sapping Blow intent and two-action Weakened status, with Cleric cleansing and persisted combat state.
- [ ] Further enemy behavior patterns and additional status effects.
- [x] Objective completion tracking and extraction-gated prototype reward.
- [ ] Supplies and additional objective reward types.
- [x] Automated tests for a complete solo expedition success/death path.

## Phase 4 — Multiplayer domain and trust model
- [x] Party membership cap, readiness, and dungeon vote domain model (local rules only).
- [ ] Character selection and ownership validation.
- [x] Party creator is leader; leader resolves tied top dungeon votes; earliest remaining member inherits leadership when the leader leaves.
- [x] Membership changes clear readiness and votes before the party can proceed again.
- [ ] Versioned client/server intent protocol.
- [ ] Authoritative session and combat outcome service.
- [ ] Reconnect, abandonment, and disconnect policy.
- [ ] Transactional persistence for death, extraction, and loot.
- [ ] Duplicate, stale, replayed, and unauthorized intent tests.
- [ ] Four-player end-to-end session tests.

## Phase 5 — Systems integration and balance
- [x] Application/session service connecting hub, roster, solo run, and persistence.
- [x] Persist and resume an active solo expedition after reload.
- [x] Roll back in-memory state when a save adapter reports failure.
- [x] Complete local browser save/load and schema migration boundary.
- [x] Deterministic combat simulation matrix covering all three Catacombs encounters, all initial classes, five equipment loadouts, three starting-health levels, zero-to-two bandages, Bleeding/Poison counterplay, defensive responses, and class abilities (810 scenarios).
- [x] Keyboard-driven debug playthrough flow for recruitment, hub preparation, dungeon traversal, combat, loot, hazards, extraction, and retreat (temporary non-visual prototype).
- [x] Automated end-to-end Catacombs vertical-slice acceptance test covering recruitment, naming, traits, equipment, all optional objectives, extraction rewards, injuries, facility treatment, persistence, and reload.
- [ ] Accessibility and production input behavior requirements.
- [ ] Performance and failure-recovery checks.

## Phase 6 — Visuals, audio, and user experience (intentionally last)
- [ ] First-person exploration presentation with no visible hands/weapons.
- [ ] Combat encounter presentation and full-body active character.
- [ ] Exploration/combat transitions.
- [ ] Hub, roster, inventory, and party interfaces.
- [ ] Final art direction, owned/licensed asset pipeline, animation, lighting, and effects.
- [ ] Sound design, music, feedback, and accessibility polish.
- [ ] Browser visual QA and performance optimization.

## Phase 7 — Release and native mobile
- [ ] Browser compatibility, security, and release packaging.
- [x] Save backup/restore and migration validation.
- [ ] Closed playtest and final balance iteration.
- [ ] Touch input, responsive layouts, safe areas, and mobile lifecycle.
- [ ] Native mobile packaging and QA.

## Current next action
Add further dungeon content/objective types, finish balance and failure-recovery checks, and prepare the multiplayer protocol boundary. Keep all visual and audio production out of scope until Phase 6. Keep all visual and audio production out of scope until Phase 6.
