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

Compose the handless first-person view around a clear vanishing point, with successively smaller wall and floor details leading toward a dark threshold. Use a restrained edge vignette and warm torch pools to keep the center sightline legible. During forward travel, move all corridor edges on the same eased transform over a continuous dark backing so the texture seams remain joined. Keep the room name and depth above a compact adventurer health strip; place the current clue or hazard immediately above the action panel. Show danger and damage before the player commits to a trap. At a junction, label the route choice plainly and keep all forward paths reachable from the controls. Loot, inspection, rescue, locks, interactions, journal access and extraction remain available through their state-appropriate actions.

The Catacombs entrance uses the existing illustrated iron gate crop from `Textures/environment/mai-image-2-6 (5).png`. It remains a focal illustration inside the procedural corridor scene rather than a replacement for the full environment. The source image has a dark opaque background; rectangular clipping bounds the crop, but its dark edge may still read as a panel. The provided PNG's creator and license are not recorded in the repository, so distribution rights remain unresolved. Do not treat it as cleared external art until provenance is confirmed.
