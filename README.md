# Dark Dungeon

A 1–4 player cooperative dark-fantasy dungeon RPG about building a roster of adventurers, risking them in hostile expeditions, and living with permanent consequences.

**Engine:** Defold  
**First release target:** Browser (HTML5/Web)  
**Later target:** Native mobile  
**Repository:** https://github.com/Macilvoy/DarkDungeon

## The game in one sentence

Recruit and develop a band of adventurers, prepare an expedition, descend into a hostile dungeon alone or with up to three other players, and try to return with your people and your loot intact.

## Creative direction

Dark Dungeon combines the party investment and tactical pressure of *Darkest Dungeon*, the oppressive atmosphere and brutality of *Fear & Hunger*, the expedition and equipment loop of *Dark and Darker*, and the lasting emotional consequences of *XCOM 2*.

The visual direction blends *Darkest Dungeon*'s dramatic illustrated characters with the unsettling medieval illustration language of *Vermis*. This repository contains no generated final artwork; art will be created separately and imported as tracked game assets when ready.

### Two camera modes

- **Exploration:** first-person view from the adventurer's eyes, looking into the dungeon. No visible hands or weapons. Tight framing, limited visibility, oppressive spaces, environmental clues, and sound should make exploration claustrophobic and threatening.
- **Combat:** a distinct encounter composition inspired by *Fear & Hunger*. The camera is behind the adventurer and faces the threat; the active character is shown as a complete figure when taking their action. The active character and their action must be immediately readable.

The transition between these modes is an intentional dramatic beat. See [GAME_DESIGN.md](docs/GAME_DESIGN.md).

## Core loop

1. Recruit an adventurer and build a persistent roster.
2. Customize, train, equip, and select the character(s) for an expedition.
3. Enter alone or form a party of up to four players.
4. Select a dungeon (party vote in multiplayer).
5. Explore, fight, manage supplies, pursue objectives, and collect loot.
6. Extract with rewards or suffer the consequences of failure.
7. Characters who die are permanently lost; survivors return to the hub and progress.

## Project status

This repository starts with the product/design foundation and a minimal Defold bootstrap project. The first playable milestone is a small solo expedition proving the two camera modes, basic exploration, an encounter, extraction, and permanent character death. Online multiplayer follows after the core loop is validated.

See:
- [Game Design Document](docs/GAME_DESIGN.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap](docs/ROADMAP.md)
- [Decision Log](docs/DECISIONS.md)
- [Contributing and local setup](CONTRIBUTING.md)

## Local development

1. Install the current stable Defold editor from https://defold.com/download/.
2. Clone this repository.
3. Open the repository's `game.project` file in Defold.
4. Build and run using the Defold editor.

The initial project is intentionally a small bootstrap. Detailed implementation milestones and validation expectations are in the roadmap.

## Scope and principles

- Windows is the initial development environment; keep platform-specific code behind small adapters so mobile remains feasible.
- Browser is the first shipping target; native mobile is a later target.
- Design for 1–4 players, but prove the solo gameplay loop before implementing online matchmaking.
- Multiplayer progression, character ownership, dungeon outcomes, loot, and permadeath must ultimately be server-authoritative.
- Keep the architecture proportionate to an indie game; do not introduce distributed infrastructure without a demonstrated need.
- No Codex dependency. Development workflow is Git/GitHub + Defold + ordinary local tools.
