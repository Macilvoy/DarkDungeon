# Technical architecture

## Runtime
- game/domain contains deterministic class, character, item, combat and dungeon definitions and rules.
- game/services/profile.lua owns persistent roster and lifecycle invariants. hub.lua handles prices, training, treatment and sales. recruitment.lua generates candidates.
- expedition.lua manages room state, hazards, objectives, loot and outcomes. solo_run.lua integrates combat and character consequences.
- application.lua coordinates mutations, save-on-success and rollback on save failure.
- save_service.lua and save_migrations.lua validate and migrate schema v18 profiles. platform/defold_save.lua adapts sys.save and sys.load, including backup storage.
- main/main.script receives commands and sends status chunks. main/main.gui_script renders portrait screens and handles taps. dev_controls.lua translates commands and formats status.
- assets/environment/dungeon.atlas uses SBS brick and cave textures. The GUI uses replaceable procedural silhouettes and a fallback texture.
- party.lua and party_protocol.lua implement local membership, readiness, voting and versioned intent validation.

## State and safety
Domain rules must remain independent of Defold. Persist the active expedition in the profile. Preserve stable character IDs, inventory counts, encounter state, and resolved outcomes. Economy operation IDs support replay-safe transactions. Reject invalid operations and preserve valid saves on failure.

## Online boundary
No online server or matchmaking is implemented. A future trusted service must authenticate users, validate ownership and intents, own combat and rewards, and commit outcomes once. Bind player IDs to authenticated connections. Test stale messages, replays and reconnects.

## Verification
See [TESTING.md](TESTING.md). Lua tests cover rules and simulated UI. Defold HTML5 compilation checks packaging. Manual visual testing remains necessary.
