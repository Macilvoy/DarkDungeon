# Company Refuge

The Refuge is the persistent company management hub. The player selects an available leader before deployment.

| Service | Current behavior |
| --- | --- |
| Recruitment | Three class candidates, deterministic rotation, free first hire and free replacement after total loss |
| Roster | Up to eight living adventurers, explicit selection |
| Armory | Equip owned weapons and armor, returning replaced gear to storage |
| Training | Increase power, defense or max HP by one for a level-based cost |
| Market | Buy supplies and gear, sell stored non-quest items for half base cost rounded down |
| Infirmary | Treat Wounded and restore missing health separately |
| Buildings | Upgrade Training Hall, Blacksmith, Infirmary and Recruitment Hall |
| Expeditions | Select Catacombs or Drowned Chapel, resume active run |
| Memorial | View fallen adventurers and their recorded causes |

## Prototype prices
Additional hires cost 50 gold before discounts. Training costs 25 gold per level before discounts. Healing costs one gold per missing HP before discounts. Wounded treatment costs 30 gold before discounts. Facility upgrades cost 50 then 100 gold. Each facility has two upgrade levels. Training, care and recruitment discounts are 10% per level. Blacksmith purchases receive 5% per level. Values are subject to balance testing.

Starting inventory contains two bandages, a rusty sword and leather armor, with 100 gold. Quest items and equipped gear cannot be sold. Hub mutations are unavailable during an active expedition. Stable operation IDs can make retries replay-safe.
