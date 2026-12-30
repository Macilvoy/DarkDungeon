# Development Roadmap

**Status:** Solo portrait prototype implemented. Visual QA and further gameplay work remain. Final art and audio remain replaceable; gameplay rules must not depend on specific artwork.

## Guiding strategy
Keep domain rules in plain Lua modules that can be tested without launching Defold. Use the Defold build as a compile/package gate. A compiling project is not a completed playable game. Visual work uses replaceable placeholder resources until the final owned/licensed asset set is selected.

## Phase 0 — Project foundation
- [x] Create repository documentation and design baseline.
- [x] Add minimal Defold bootstrap project.
- [x] Open project successfully in Defold on Windows.
- [x] Add automated HTML5 Defold build.
- [ ] Record tested editor/engine version and verify a local HTML5 browser launch.

## Phase 1 — Character, roster, and persistence
- [x] Data-driven initial class definitions (Knight, Rogue, Cleric).
- [x] Persistent character identity, naming, recruitment, equipment, progression, history, and permanent death.
- [x] Versioned profile persistence, migrations, primary/backup recovery, and regression tests.
- [ ] Full progression balance.

## Phase 2 — Hub and economy systems
- [x] Recruitment, roster lifecycle, hub workflow, training, equipment, consumables, facilities, and idempotent economy transactions.

## Phase 3 — Dungeon and solo expedition systems
- [x] Catacombs and Drowned Chapel data, navigation, encounters, hazards, objectives, loot, retreat, extraction, and save/resume.
- [x] Combat intent, class abilities, status effects, hazards, and deterministic balance fixtures.
- [ ] Further dungeon content, trap types, enemy behavior, and objective types.

## Phase 4 — Multiplayer domain and trust model
- [x] Local party rules and versioned party intent validation boundary.
- [ ] Character ownership validation, authoritative sessions/combat, reconnect/disconnect policy, transactional outcome persistence, and four-player end-to-end tests.

## Phase 5 — Systems integration and balance
- [x] Application/session service and persisted solo expedition resume.
- [x] Automated vertical-slice acceptance and save-recovery tests.
- [ ] Accessibility, production input, performance, and failure-recovery checks.

## Phase 6 — Visuals, audio, and user experience
- [x] Establish a replaceable fallback texture resource.
- [x] Add an initial dark-fantasy HUD and layered exploration/encounter presentation shell.
- [ ] First-person exploration scene composition with proper environment assets, depth, lighting, and interaction feedback.
- [ ] Combat encounter art with a full-body active character, readable enemy silhouettes, and action feedback.
- [ ] Hub, roster, inventory, memorial, and party interfaces wired to production actions.
- [ ] Responsive layouts, accessibility, input prompts, transitions, animation, VFX, and sound.
- [ ] Browser visual QA and performance optimization.

## Phase 7 — Release and native mobile
- [ ] Browser compatibility, security, release packaging, and closed playtest.
- [ ] Touch input, responsive safe areas, native mobile packaging, and QA.

## Portrait solo milestone

- [x] Connect recruitment exit, equipment, training, market, building upgrades, infirmary and memorial pages to the persistent company.
- [x] Add layered brick and cave passages, moving walls, room landmarks and class silhouettes.
- [x] Show both health bars, intent, combat effects, objective rewards, retreat confirmation and the return report.
- [x] Exercise the touch handlers with simulated GUI nodes through extraction, retreat, death and recovery.
- [x] Wire Refuge services and expedition routes to touch actions; add a roster dossier with history and rename choices.
- [x] Check simulated portrait button bounds on both axes, button hit-area overlap, non-nil colors, dossier navigation and an isolated full-roster layout.

## Current next action
The mobile front end is the current milestone. Review selection, naming, tavern, roster and town on physical phones. Follow with expedition preparation, exploration, combat, results and multiplayer parity in that order.


Review the fresh Bob release bundle in a browser at phone and desktop portrait sizes. Check actual font fit, contrast, clipped art, layer seams during travel, damage feedback and rapid taps. The `wasm-web` bundle succeeded with Defold 1.14.2 after the latest atlas and GUI changes; browser QA is still pending. Balance sale and care prices across several runs. Replace temporary combat silhouettes as character art becomes available.
