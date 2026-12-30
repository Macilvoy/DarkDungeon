# Characters

## Identity
Characters have persistent IDs, names, class, one trait, stats, level, experience, equipment, injuries, status and history. The roster opens a dossier for each living adventurer, showing their trait, XP progress, equipped weapon and armor, current stats, injuries, and recent company history. The Refuge links directly to the selected leader's dossier. History entries cover recruitment, renaming, equipment, level-ups, injuries and expedition outcomes.

Names can be changed through the application service. The portrait prototype offers four touch friendly calling names (Mara, Dain, Neris and Vey); typed free text and appearance customization remain planned. The UI command validates names as 2–24 letters, spaces, apostrophes or hyphens before calling the existing application rename operation. The rename is saved through the application boundary and recorded in character history.

## Classes

| Class | Base HP / power / defense / speed | Ability |
| --- | --- | --- |
| Knight | 32 / 7 / 4 / 4 | Shield Bash adds damage and guards the next hit |
| Rogue | 22 / 8 / 2 / 8 | Precision Strike adds damage and ignores Brace |
| Cleric | 26 / 5 / 3 / 5 | Restorative Prayer heals, cleanses or wards |

Abilities are once per encounter. Traits modify base stats and persist. Candidate traits are visible before hiring. Occultist, Ranger and Barbarian remain ideas for later evaluation.

## Progression and loss
Experience thresholds scale with level. Level-ups increase max HP and power and restore some health. Training provides separate paid stat increases and Guild skills improve power, defense or max health. Returning at or below 25% health can apply Wounded, reducing max HP by four. Treatment removes temporary injuries and disease without filling the new HP capacity; permanent limb injuries cannot be treated. The Catacombs bone shelf can permanently crush an arm, and the contaminated Chapel latch can cause Infection. Both hazards explain their consequence before the player chooses to trigger them or spend a disarm kit.

Death permanently removes deployment eligibility. Preserve a memorial snapshot and history. Current equipped gear remains on the dead record and is unavailable for reuse. Loot carried on death is lost. Downed rescue and multiplayer equipment recovery remain open design decisions.

## Dossier verification

`tests/lua/test_dossier.lua` checks dossier status, trait and gear serialization, rename validation, history, and persistence after application reload. `tests/lua/test_portrait.lua` exercises dossier navigation from the Refuge and roster screens and performs a touch rename. All Lua suites passed under Lupa's Lua 5.1 runtime.
