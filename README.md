# Dark Dungeon

A 1–4 player cooperative dark-fantasy dungeon RPG about building a roster of adventurers, risking them in hostile expeditions, and living with permanent consequences.

**Engine:** Defold  
**First release target:** Browser (HTML5)  
**Later target:** Native mobile  
**Repository:** https://github.com/Macilvoy/DarkDungeon

## Game direction
Recruit and develop adventurers, prepare expeditions, explore hostile dungeons, fight, collect loot, and try to extract alive. Character death is permanent. Exploration is intended to be first-person; combat has a distinct encounter view. Visual and audio work is deliberately deferred until gameplay systems are implemented and tested.

## Development status
The repository contains the Defold bootstrap, automated HTML5 build validation, and the first systems foundation:
- Data-driven Knight, Rogue, and Cleric definitions.
- Character creation, naming, stats, experience, and lifecycle.
- Recruitment, roster, equipment transfer, inventory, deployment, permadeath, and memorial records.
- Versioned profile and replaceable save adapter.
- Four-player party cap, ready checks, and dungeon voting.
- Lua 5.1 regression tests run in CI.

Dungeon generation, combat, hub economy, a complete solo expedition, online matchmaking, and authoritative multiplayer are not complete yet. See docs/ROADMAP.md for remaining work.

## Development
1. Install Defold from https://defold.com/download/.
2. Clone this repository and open game.project.
3. Run pure domain tests with Lua 5.1: lua5.1 tests/lua/test_gameplay.lua.
4. Build the HTML5 target in Defold.

GitHub Actions runs both the Lua regression tests and Defold HTML5 build on pushes and pull requests.

## Principles
- Windows is the initial development environment; keep platform-specific APIs behind adapters.
- Browser first; native mobile later.
- Design for 1–4 players, but complete solo gameplay before online matchmaking.
- Online progression and expedition outcomes must be server-authoritative.
- Keep architecture proportionate to a small indie game.
