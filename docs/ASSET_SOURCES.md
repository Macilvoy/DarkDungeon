# Curated Third-Party Asset Sources

This document records candidate assets researched for Dark Dungeon. A listing here is not an assertion that the asset has been downloaded, imported, or visually approved in-game.

## Art direction constraints

Dark Dungeon is a portrait-first 2D dark-fantasy game with two distinct presentation modes:

- Exploration is a forward-facing, first-person corridor/room view with no visible player hands or weapon.
- Combat uses a separate encounter composition showing the active adventurer as a complete figure facing the threat.
- The overall target is bleak, restrained, illustrated dark fantasy inspired by Darkest Dungeon and Vermis, without copying their artwork or interface.

Prefer coherent asset families over mixing unrelated styles. Use web images as references only unless the original asset licence explicitly permits redistribution and game use. Do not import assets with unclear licences. Record original creator, source URL, licence, and any attribution requirements.

## High-priority candidate: first-person environment

### Old School Dungeon Crawler Pack — Screaming Brain Studios

- Source: https://screamingbrainstudios.itch.io/dungeon-crawler-pack
- Creator page: https://screamingbrainstudios.com/dl-first-person-dungeon-crawler/
- Licence: CC0 1.0 / public domain, according to the creator and itch.io listing.
- Contents: 189 wall, floor, ceiling and decoration pieces, including light/medium/dark brick themes; separate cave-wall add-on.
- Download files listed by the creator: `SBS - Dungeon Crawler Pack.rar` (1.4 MB) and `SBS - Cave Walls Addon.rar` (1.2 MB).
- AI disclosure: itch.io listing states no generative AI was used.
- Fit: unusually close to the game's first-person exploration camera and useful for replacing the current geometric corridor. It is an old-school/retro asset style, so treat it as a prototype environment set until it has been compared against the supplied environment artwork.
- Caveat: the creator's page describes these as modular pieces for composing first-person scenes; the pack is not a complete finished dungeon level.

## Character and creature candidates

### Dark Fantasy Pixel Pack — willYEE

- Source: https://willyee.itch.io/dark-fantasy-pixel-pack-54-characters-25-monsters-455-weapons
- Licence: CC0, according to the listing.
- Contents: 54 characters, 17 enemies, 8 bosses, weapon icons and effects; sprite sheets use consistent character cells.
- Fit: useful as a large source of placeholder character/enemy silhouettes and item icon coverage. The pack is designed for side-scrolling action RPGs, so its character facing and animation framing do not automatically satisfy Dark Dungeon's rear-view combat requirement.
- Decision: inspect before importing; do not force it into the final combat scene if the perspective is wrong.

### 1-Bit Doomsphere Charset — BUTTERHANDS

- Source: https://getassetpack.com/asset/doomsphere-charset
- Licence: CC0, according to the listing.
- Contents: 42 fantasy characters, including humans, skeletons, orcs, elves, vampires, werewolves and beasts; idle animation; individual sprites and sprite sheets.
- AI disclosure: listing marks it as no-AI.
- Fit: possible low-resolution enemy/roster placeholder source. The monochrome 32×32 aesthetic is not a final-art match.

### SpriteCanvas CC0 Fantasy Sprite Sheets

- Characters/effects: https://spritecanvas.itch.io/free-cc0-fantasy-sprite-sheets
- Monsters: https://spritecanvas.itch.io/free-cc0-monster-sprites
- Props: https://spritecanvas.itch.io/free-cc0-animated-props
- Licence: CC0, according to each listing.
- Contents: animated fantasy characters, slime/mushroom/goblin/golem monsters, combat effects, chest, coin, torch, campfire, potion, crystal, lantern and banner.
- Fit: useful for quick animation/effect placeholders and testing sprite-sheet import. Style and perspective must be checked before mixing with other art.

## UI candidates

### GDevelop Dark Fantasy UI

- Source: https://gdevelop.io/asset-store/free/dark-fantasy-ui-dark-fantasy-ui
- Licence: CC0, according to the asset-store listing.
- Contents: 79 assets including buttons, panels, bars, dialogs, menus, inventory, character selectors, upgrade selectors and touch controls.
- Fit: promising for interface prototyping. Confirm the downloadable source files and inspect actual formats before adapting them to Defold.

### GDevelop Runeforge UI

- Source: https://gdevelop.io/asset-store/free/runeforge-ui-runeforge-ui
- Licence: CC0, according to the asset-store listing.
- Contents: 80 assets in a forged iron, gold and ruby dark-fantasy style, including buttons, panels, inventory, menus and touch controls.
- Fit: visually closer to the game's restrained medieval interface direction than generic bright fantasy UI. Inspect the actual assets and source formats before use.

## Item icon candidates

### Medieval Icons | Inventory +284 — Wenrexa

- Source: https://getassetpack.com/asset/oga-medieval-icons-inventory-284
- Licence: CC0, according to the listing.
- Contents: transparent PNG medieval item icons at multiple sizes, including armour, food, potions, rings, tools and weapons.
- Fit: potential broad placeholder icon set. Verify palette and style consistency before importing.

## Existing project-provided art

The repository already contains creator-supplied image files under `Textures/characters/` and `Textures/environment/`, plus `assets/textures/T_Fallback.jpg`.

- Keep these original files unchanged.
- The fallback JPG is a 2×2 flat placeholder and is not production art.
- The supplied PNGs should be visually reviewed and mapped to specific game uses before integration; their filenames are not meaningful asset identifiers.
- Do not make gameplay logic depend on artwork filenames or dimensions.

## Import and approval checklist

Before adding any pack to the game:

1. Obtain the original archive from its creator's download page.
2. Inspect every image and the archive's README/licence text.
3. Verify licence and AI disclosure from the creator's own page where possible.
4. Check image dimensions, transparency, sprite-sheet layout, animation frame order, pivots, and tileability.
5. Convert/crop only where necessary; preserve untouched source files in a clearly named source folder.
6. Add an attribution/source record even for CC0 assets.
7. Create Defold atlases/materials only for reviewed assets.
8. Build the HTML5 target and run gameplay tests after integration.

## Imported source-pack assets

The creator-provided SBS - Dungeon Crawler Pack/ and SBS - Cave Walls Addon/ folders were added to the repository by the project owner.

The first integration atlas, assets/environment/dungeon.atlas, references only existing source files and does not duplicate or modify them:

- Brick 1 Layer 1 center, left, right, top, and bottom wall modules.
- Limestone Cave Layer 1 center module for the expedition scene.

main/main.gui_script uses the Brick 1 stone surface in the Refuge and switches the tiled location backdrop to the Limestone Cave surface during an expedition. This is an initial material integration, not the final first-person corridor composition. The modular side/top/bottom pieces remain available for a later perspective scene built from a complete wall/floor/ceiling composition.

The atlas uses the original PNGs in place. Keep the source folders unchanged. Before adding the remaining brick/cave variants, inspect the scene in Defold and choose a coherent palette; avoid adding every variant to one atlas without a concrete scene use.

## Current status

The first environment texture integration is in progress. Character, enemy, combat-background, and menu UI asset packs remain unimported; the existing user-provided character/environment PNGs still need visual review and mapping. The next art milestone is a proper portrait first-person corridor composition using the modular wall, floor, ceiling, and decoration pieces, followed by a separate full-character combat composition.
