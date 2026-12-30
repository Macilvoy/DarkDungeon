# Dungeon exploration

## Direction
Use first-person, handless exploration with restricted sightlines. Move forward through a sequence of tiles and rooms. Offer choices at junctions and ensure a route to the exit. Optional branches rejoin the main route. Avoid repeated travel or meaningless actions.

## Current prototype
The room graph is handcrafted. Forward connections drive the visible choices. The underlying service also contains general connections and an emergency retreat operation. The UI exposes retreat through the journal between encounters. Whether to retain that exception in the final design remains open.

- Catacombs begins at Buried Gate. The Flooded Crypt contains the Grave Watcher and a key for the Sanctum. The optional Bone Ossuary contains a Bone Archer, a shelf hazard and an iron sword. Forgotten Cells contains a Cell Warden and a prisoner. The Silent Sanctum holds the reliquary and exit.
- Drowned Chapel begins at the Flooded Narthex with a poison latch. The Sunken Choir contains the Bell Keeper. The Drowned Sanctuary contains the Drowned Prior and bell interaction.

## Interactions
Inspect rooms to reveal discovery text. Resolve hazards using a disarm kit or accept damage. Resolve encounters before moving or collecting loot. Collect each room's loot once. Unlock the Sanctum with its consumed key. Interact with named objects or prisoners after combat.

Objectives track enemy defeats, discoveries, collected items and interactions. Objective gold is awarded on extraction. Current retreat keeps collected loot and forfeits objective gold. Death forfeits carried loot. Show consequences before confirmation.

## Presentation
Layer brick and limestone sprites in perspective. Animate travel and torch light. Keep the scene visible above a restrained action area. Give rooms distinct landmarks and communicate threats before commitment.
