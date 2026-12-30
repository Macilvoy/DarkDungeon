# Dark Dungeon development instructions

## Start here

Read [the design document](docs/GAME_DESIGN.md), [decisions](docs/DECISIONS.md), [roadmap](docs/ROADMAP.md) and [architecture](docs/ARCHITECTURE.md). Use [the design index](docs/README.md) to find the relevant feature specifications. Check the current code and tests before changing behavior.

## Product requirements

- Defold, 2D, portrait-first 720 × 1280. Browser first, native mobile later. Support 1–4 players in the design. Online play remains unfinished.
- Company Refuge is the main management screen. Provide visible access to recruitment, roster, armory, training, supplies, expeditions and memorial. Market, infirmary and buildings serve related functions.
- Start with three free class choices. Require explicit character selection. Preserve permadeath and free replacement when no survivors remain.
- Exploration is first-person without hands or weapons. Use forward-moving dungeon tiles, meaningful junctions and a reachable exit. Combat shows the full active adventurer from behind facing the enemy.
- Resolve enemy turns automatically after a player action. Show intent and results. Keep text legible and controls within the portrait viewport.
- Use external, appropriately licensed art or existing assets. Do not generate artwork. Record provenance and license before adding third-party assets. Preserve SBS source files and replaceable fallback resources.
- Keep proposed mechanics and balance values marked provisional. See the decision log for open questions.

## Development

- Keep deterministic rules in plain Lua under game/domain and game/services. Keep Defold APIs in presentation and platform adapters.
- Route mutations through application.lua and preserve save migration, rollback and outcome invariants. Never grant rewards from GUI code.
- Run Lua 5.1 tests from the repository root. See [testing](docs/TESTING.md). Run the Defold HTML5 build and inspect the changed screen in Defold or a browser when possible.
- Update the relevant design, architecture, roadmap and decision documents with changes. Mark actual verification honestly.
- Inspect git status before editing. Preserve user changes. Never commit credentials, local saves or generated build output.

## Handoff

Read [the current handoff](docs/HANDOFF.md) for the next milestone and known gaps. Record completed work, verification and remaining work when ending a development session.
