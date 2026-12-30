# Technical architecture

## Runtime
- The mobile HTML template queues pointer phases and founder name edits for the GUI. Native input feeds the same gesture state. The HTML field never writes a profile. Confirming a name sends one founder command. Purchases and timed services keep a pending action in the GUI until confirmation, then use the existing application path. No schema change is required.
- game/domain contains deterministic class, character, item, combat, dungeon, expedition-mode, skill, quirk and town definitions and rules.
- game/services/profile.lua owns persistent roster and lifecycle invariants. application.lua coordinates founder recruitment, party outcome commits, rotating expedition offers and town mutations. town.lua handles timed services, treatment, rest, training, trade and depth-rank progression; hub.lua retains the legacy supplies, equipment and facility operations.
- expedition.lua manages room state, hazards, objectives, loot and outcomes. solo_run.lua integrates combat and character consequences.
- application.lua coordinates mutations, save-on-success and rollback on save failure.
- save_service.lua and save_migrations.lua validate and migrate schema v21 profiles, including accumulated extracted-depth town progression, party binding, and active finish-mode compatibility. platform/defold_save.lua adapts sys.save and sys.load, including backup storage.
- main/main.script receives commands and sends status chunks. game/services/dev_controls.lua translates commands and formats status snapshots, including character dossier and history records. main/main.gui_script parses those snapshots, renders the portrait Refuge through expedition screens, and routes touch/mouse taps back as commands. GUI rendering remains presentation-only; application and service methods own mutations and rewards.
- assets/environment/dungeon.atlas uses SBS brick/cave textures and existing character/gate sheets. The GUI stencil-clips atlas character sheets to source-pixel regions for Refuge and recruitment cards without editing source images; this is presentation-only and does not map class data to gameplay rules. Source provenance and license status are recorded as unknown in [ASSETS.md](ASSETS.md). Replaceable procedural silhouettes and a fallback texture remain available.
- party.lua and party_protocol.lua implement local membership, readiness, voting and versioned intent validation.

## State and safety
Domain rules must remain independent of Defold. Persist the active expedition in the profile. Preserve stable character IDs, inventory counts, encounter state, and resolved outcomes. Economy operation IDs support replay-safe transactions. Reject invalid operations and preserve valid saves on failure.

## Party boundary
`server/loopback.py` and `game/services/loopback_party.lua` provide a local prototype transport. Party GUI code sends intents and renders server snapshots. A terminal authoritative per-player result is posted through `party_commit_result`; application.lua verifies the persisted party/player/character binding and idempotent operation ID before applying health, outcome, gold, loot and banked expedition experience. Explicit server missing-session responses can release the matching persisted binding; transport failures cannot. The local server remains unauthenticated, in-memory and unsuitable for public hosting.

## Verification
See [TESTING.md](TESTING.md). Lua tests cover town services, party result replay, migration, legacy run compatibility, finish gates and simulated UI. Defold HTML5 compilation checks packaging. Manual visual testing remains necessary.

The portrait harness checks both viewport axes, pairwise button hit-area separation, non-nil GUI colors, dossier flow and an isolated eight-member roster. All Lua suites passed under Lupa's Lua 5.1 runtime, with a fresh runtime for each suite. A fresh Bob release bundle for `wasm-web` succeeded with Defold 1.14.2 after the current atlas and GUI changes. Browser visual QA remains pending.
