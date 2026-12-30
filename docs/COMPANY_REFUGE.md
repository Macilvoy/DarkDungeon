# Company Refuge

The Refuge is the persistent company management hub. The player selects an available leader before deployment.

| Service | Current behavior |
| --- | --- |
| Recruitment / Stagecoach | Three class candidates, deterministic rotation, atomic free founder hire and rename, free replacement after total loss |
| Roster | Up to eight living adventurers, explicit selection |
| Armory | Equip owned weapons and armor, returning replaced gear to storage |
| Guild | Train stats and skills; skill bonuses apply to combat and maximum health |
| Sanitarium | Restore missing health or treat temporary injuries and disease; permanent limb injuries cannot be treated |
| Tavern / Chapel | Reduce stress and remove eligible quirks, with quirk-based access restrictions |
| Hotel | Recover stress and realize banked expedition XP; levels are gained only during rest |
| Blacksmith | Buy, sell, equip and upgrade weapons and armor |
| Market / Nomad Wagon | Trade supplies and gear in the Market; trade trinkets and artifacts at the Wagon |
| Town Hall | Upgrade roster capacity within F–S quotas earned through cumulative extracted depth |
| Expeditions | Choose a rotating normal, mandatory-task or boss finish; resume active run |
| Graveyard | View fallen adventurers and their recorded causes |

Timed service use makes the adventurer unavailable and clears the selected leader. The injected clock restores availability when the service duration expires. Ranks advance from successful extracted depth; each rank sets a roster quota, and Town Hall upgrades explicitly raise current capacity up to that quota. Higher rank increases enemy health, power and defense and raises deterministic chances for rare wagon goods in dungeon loot. Durations, costs, rank thresholds, challenge scaling and capacity quotas are provisional.

## Prototype prices
Additional hires cost 50 gold before discounts. Training costs 25 gold per level before discounts. Healing costs one gold per missing HP before discounts. Wounded treatment costs 30 gold before discounts. Facility upgrades cost 50 then 100 gold. Each facility has two upgrade levels. Training, care and recruitment discounts are 10% per level. Blacksmith purchases receive 5% per level. Values are subject to balance testing.

Starting inventory contains two bandages, a rusty sword and leather armor, with 100 gold. Quest items and equipped gear cannot be sold. Hub mutations are unavailable during an active expedition. Stable operation IDs can make retries replay-safe.

## Refuge screen structure

The 720 × 1280 refuge screen orders decisions from company state to action:

1. The selected leader (or the missing-leader prompt) sits in a framed summary with health, gear, combat stats and wound state.
2. The service board exposes roster, recruitment, armory, training, infirmary, supplies, buildings and memorial as two-column touch targets.
3. A wide final action opens expedition preparation, asks for a leader, or begins first recruitment according to company state.

Recruitment cards present a candidate name, class role, defining trait and price together. The roster marks the chosen leader separately and shows level, class, health and lifecycle status per person. Service screens repeat the active adventurer summary so purchases and care stay tied to an identifiable person. The memorial groups each fallen name with class, cause and last known dungeon room. Expedition preparation describes both available routes and keeps the selected adventurer's health and equipment beside the descent actions. These are UI improvements only; commands still pass through the existing application and service layer.

Presentation uses the existing charcoal, brass, parchment and danger colors. The Refuge leader panel and recruitment cards use stencil-clipped views of existing character sheets; original sheets remain unchanged and their provenance/license is unverified. Candidate traits and status text are shown from the current status snapshot. The dossier supports a small set of touch rename choices and recent history, while typed free-text naming, full history browsing, appearance customization, detailed stat comparison, safe-area testing and browser visual review remain unfinished. Prices and facility effects above remain provisional.

## Verification record

`tests/lua/test_portrait.lua` and all other Lua suites passed under Lupa's Lua 5.1 runtime, with a fresh runtime for each suite. Coverage includes recruitment, selection, armory, training, expedition, market, care, retreat, death, memorial, replacement, both-axis bounds, button overlap and edge taps. This headless check verifies command wiring and simulated touch bounds; it does not replace a Defold/browser visual review.
