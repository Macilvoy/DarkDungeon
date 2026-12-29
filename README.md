# Dark Dungeon

A 1–4 player cooperative dark-fantasy dungeon RPG about building a roster of adventurers, risking them in hostile expeditions, and living with permanent consequences.

**Engine:** Defold  
**First release target:** Browser (HTML5)  
**Later target:** Native mobile  
**Repository:** https://github.com/Macilvoy/DarkDungeon

## Game direction
Recruit and develop adventurers, prepare expeditions, explore hostile dungeons, fight, collect loot, and try to extract alive. Character death is permanent. Exploration is intended to be first-person; combat has a distinct encounter view. Visual and audio work is deliberately deferred until gameplay systems are implemented and tested.

## Development status
The repository contains the Defold bootstrap, automated HTML5 build validation, and a growing systems foundation:
- Data-driven Knight, Rogue, and Cleric definitions.
- Character creation, naming, stats, experience, and lifecycle.
- Persistent candidate-based recruitment, first-hire/later-hire costs, an eight-living-adventurer roster cap, equipment transfer, inventory, deployment, permadeath, character expedition histories, and detailed memorial records.
- Versioned profile (schema v11), explicit save migration, and primary/backup recovery.
- Hub workflow state snapshot for onboarding, roster management, prepared deployment, and active expeditions; training with persistent Training Hall discounts/upgrades and fixed-price purchases.
- Catacombs navigation with an optional Ossuary/Bone Archer encounter, a provisional primary objective, key-gated sanctum door, telegraphed Ossuary hazard with disarm-kit/damage choices, enemy intent telegraphs, a defensive Guard action, temporary Bleeding status with Bandage cleansing, room-discovery, item-recovery, and one-time reliquary-interaction objectives, combat consumables, loot, extraction-gated rewards, retreat, and permadeath integrated in a solo-run application service.
- Four-player party cap, ready checks, leader-resolved dungeon vote ties, and deterministic leader transfer when the leader leaves (local prototype rules only).
- Deterministic 270-scenario combat balance simulator across both Catacombs encounters, including defensive responses and Bleeding/cleansing behavior: `lua5.1 scripts/combat_balance.lua` (add `--full` for scenario rows).
- Lua 5.1 domain, recruitment, save-recovery, application, memorial/history, solo-loop, and combat-balance tests run in CI.

A temporary keyboard-driven debug playthrough is available in the Defold console (see the controls printed at launch). It exercises recruitment, preparation, combat, dungeon interactions, and extraction without adding final art or UI.

This remains a systems prototype: content is small, turn-based pacing is provisional, the production presentation is still deferred, and online matchmaking/authority are not implemented. See docs/ROADMAP.md for remaining work.

## Development
1. Install Defold from https://defold.com/download/.
2. Clone this repository and open game.project.
3. Run the Lua 5.1 suites: tests/lua/test_gameplay.lua, test_solo_run.lua, test_application.lua, test_save_recovery.lua, test_recruitment.lua, test_memorial.lua, test_hub.lua, test_debug_flow.lua, and test_balance.lua.
4. Build the HTML5 target in Defold.

GitHub Actions runs all nine Lua regression/integration/balance suites and the Defold HTML5 build on pushes and pull requests.

## Principles
- Windows is the initial development environment; keep platform-specific APIs behind adapters.
- Browser first; native mobile later.
- Design for 1–4 players, but complete solo gameplay before online matchmaking.
- Online progression and expedition outcomes must be server-authoritative.
- Keep architecture proportionate to a small indie game.
