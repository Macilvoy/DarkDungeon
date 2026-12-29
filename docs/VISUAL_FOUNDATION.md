# Visual Foundation

## Intent
This is the first presentation milestone, not final art. It turns the keyboard-driven systems prototype into a readable on-screen experience while preserving the existing domain and save boundaries.

## Placeholder resource
- Universal placeholder: `/assets/textures/T_Fallback.jpg`.
- The current image is 2×2 pixels. It is a flat placeholder, not a production material or environment texture.
- GUI surfaces tint the image at draw time. Do not edit or overwrite the source file.
- Keep the resource alias stable so a future texture or atlas can replace it without changing gameplay services.

## Visual language
- Dark charcoal and near-black foundations.
- Restrained rust, bronze, parchment, and muted gold accents.
- Deep red is reserved for danger and critical health; muted green for safe/healthy state.
- Strong framing, negative space, restrained labels, and compact information hierarchy.
- Avoid glossy fantasy UI, saturated color, and decorative clutter.

## Camera requirements
### Exploration
- First-person forward view, with no visible hands, arms, weapons, or player avatar.
- Narrow sightlines and layered corridor framing should make rooms feel enclosed.
- Room names, discovered clues, threats, and interactions should be legible without a large permanent HUD.
### Combat
- Separate encounter composition.
- Show the acting adventurer as a complete figure from behind/three-quarter rear; no first-person weapon view.
- Keep enemies opposite the party and reserve clear space for intent, status, and action feedback.
- Turn-based pacing is still provisional; presentation must not hard-code turn order as a permanent rule.

## Replaceability and asset intake
- Do not embed image-specific assumptions in domain modules.
- Keep texture paths in Defold resources and presentation scripts.
- Record source, author, license, and attribution for all third-party art before shipping.
- Use placeholders until a reviewed, correctly licensed asset is assigned.
- Prefer atlases for related UI sprites and sprite animations; keep source art outside generated build output.

## Current prototype limitations
- The initial GUI shell uses primitive tinted panels and abstract silhouettes.
- It is a layout and state-feedback proof, not a finished exploration scene, combat camera, or final UI.
- Final character, enemy, environment, lighting, animation, and sound assets remain outstanding.


## Expedition HUD state pass

The prototype HUD now reflects the live expedition record more faithfully:
- Shows enemy vitality and encounter state alongside its telegraphed intent.
- Lists discovered optional objectives and whether each is complete.
- Displays the latest player action or blocked-action reason in the header.
- Keeps the current room, carried loot, injuries, hazards, roster, and supplies visible in their existing panels.

These are presentation-only additions. They do not change combat, objective, extraction, or save rules. The HUD remains a keyboard-driven prototype and still requires visual verification in the Defold runtime at the target display size.


## Room-specific exploration composition

The corridor presentation now changes its silhouette and lighting palette based on the active room name:
- Flooded and sunken spaces use colder stone, blue-green floor tones, and shallow water reflections.
- The Bone Ossuary adds scattered bone shapes and warmer, dusty stone.
- The Forgotten Cells add an iron-bar foreground.
- The choir and drowned sanctuary add a hanging bell silhouette and water reflections.

All details are generated from tintable fallback-texture GUI nodes. They are intentionally temporary composition cues, not final environment art, and do not affect dungeon navigation or encounter rules. Other rooms retain the neutral catacomb palette. Combat still switches to the separate full-body silhouette composition.


## Company refuge hub composition

When no expedition is active, the central scene now presents a separate refuge hall rather than reusing the dungeon corridor. Its placeholder composition includes a stone arch, banners, hearth, weapon rack, and training dummy. Starting an expedition switches back to the room-specific corridor; an active encounter switches to the full-body combat silhouettes.

This is a visual state change only. Recruitment, roster, training, equipment, facilities, and memorial actions remain in their existing service layer and are not yet wired to clickable production UI.


## Portrait-first presentation correction

The game's reference canvas is now portrait 9:16 (720×1280). The HUD and world composition have been rebuilt for a narrow, tall viewport rather than squeezing a desktop three-column layout into a phone screen:
- The title and company summary sit at the top.
- The refuge/corridor/encounter occupies the central vertical stage.
- The next-step journal and prototype controls are grouped below it.
- Exploration remains first-person with no visible hands; combat keeps full-body figure placeholders.
- The 2×2 fallback texture remains only a tintable layout placeholder, not finished environment art.

This is a first portrait layout pass. It still needs runtime review at browser and mobile viewport sizes, and the current controls remain keyboard prototype controls rather than touch-ready production UI.
