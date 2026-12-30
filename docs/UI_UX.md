# UI and UX

## Visual system

Use the 720 × 1280 portrait canvas. The interface palette combines charcoal, warm stone, aged brass, ivory, and oxblood. Full scene screens use generated portrait backgrounds with a low contrast text veil where needed. Keep navigation and feedback out of the way on those scenes. Buttons use a dark face, brass rules, and large readable labels.

## First launch

The company begins on a full screen carousel with three free starters. A left or right swipe changes the candidate. Each candidate screen shows its class and one short trait or role line above a single SELECT action. SELECT opens the on-screen naming keyboard; no hardware keys are used for the name. Confirm sends `founder:<candidate_id>|<name>` once, so hire, name, and selection succeed or fail together. A successful choice opens the Refuge.

## Refuge, roster, and town

The Refuge uses the selected hero scene and a compact gold, roster, health, power, and defense readout. A wound mark links to the Sanitarium only when the selected adventurer has an injury. START EXPEDITION is unavailable until a deployable adventurer is selected. The mode switch cycles solo, random party, and invite party. Solo opens the expedition selector; multiplayer uses the party presentation module.

Swipe right from the Refuge to browse the living roster. The roster carousel can move both ways and returns to the Refuge at its first entry. Swipe left to open the illustrated town map; swipe right returns. The map has eleven labeled building hotspots. Its services route to the town service pages or the existing roster, recruitment, market, and memorial pages.

## Expeditions

The expedition selector lists the currently available contracts with dungeon and finish type. Start through the `start_mode:<id>` command. Active runs show the dungeon scene full screen. A tap advances a safe, empty corridor with one forward exit; hazards, loot, interactable events, junctions, and exits require their own action. A locked exit displays its unmet requirement. The journal retains objectives and retreat confirmation.

Combat preserves the full adventurer and enemy presentation, readable intent, health values, and action controls. Player actions resolve the enemy response automatically. Outcome pages distinguish extraction, retreat, and death and preserve the existing report and memorial routes.

## Touch and accessibility

Mouse and touch share button hit areas. Carousel gestures use press, drag, and release; screen transitions slide the scene and briefly gate input. Keep labels and hit targets within the portrait viewport. Disabled actions appear subdued and do not receive a hit target. Include words or values with color-coded states. The on-screen naming keyboard is the only text entry on first launch and suppresses prototype hotkeys while open.

## Verification

`tests/lua/test_portrait.lua` simulates release-based taps, starter swipes, naming confirmation, Refuge-to-town and Refuge-to-roster gestures, existing service routes, solo flow, and outcome handling. Run the Defold HTML5 bundle and inspect the portrait layout at 720 × 1280 and 360 × 640. Check generated scene frames, clipping, type metrics, animation, and browser storage in the running build.
