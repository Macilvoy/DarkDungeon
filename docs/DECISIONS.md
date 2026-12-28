# Decision Log

This file records decisions that materially affect design or architecture. Proposed choices remain explicitly provisional until reviewed.

## Confirmed direction

### D-001 — Engine
**Decision:** Use Defold.  
**Status:** Confirmed by project owner.  
**Implication:** Runtime and project assets are authored for Defold; avoid engine-specific architecture leaking into portable game rules.

### D-002 — Platform order
**Decision:** Browser game first; native mobile later.  
**Status:** Confirmed by project owner.  
**Implication:** Browser performance and responsive desktop UI are first-release requirements. Touch input and mobile lifecycle are architectural considerations, not first-release deliverables.

### D-003 — Player count
**Decision:** Design for 1–4 players.  
**Status:** Confirmed by project owner.  
**Implication:** Solo is supported; party/session model must allow up to four participants.

### D-004 — Persistent roster and recruitment
**Decision:** First launch requires recruiting the first character. Players can later recruit additional characters and choose which character enters an expedition.  
**Status:** Confirmed by project owner.  
**Implication:** Characters are persistent owned entities, separate from the player account/profile.

### D-005 — Character customization and classes
**Decision:** Characters have classes and can be customized, including names and skins/appearance.  
**Status:** Confirmed at concept level. Exact class roster and customization scope remain open.

### D-006 — Hub loop
**Decision:** The first major screen is a dark-fantasy hub where players equip, train, upgrade, and manage characters before expeditions.  
**Status:** Confirmed at concept level. Exact facilities and economy remain open.

### D-007 — Party flow
**Decision:** Players can enter solo or form a party. Multiplayer uses matchmaking; players ready up before starting, then choose a dungeon, with group voting when multiple players participate.  
**Status:** Confirmed at concept level. Matchmaking details and vote tie behavior remain open.

### D-008 — Permadeath
**Decision:** Character death is permanent; a dead character must be replaced through recruitment.  
**Status:** Confirmed. The exact downed/rescue window and equipment loss rules remain open.

### D-009 — Camera modes
**Decision:** Exploration is first-person from the adventurer's viewpoint, looking forward into the dungeon, with no visible hands or weapons. Combat switches to a Fear & Hunger-inspired encounter view: camera behind the adventurer facing the threat, with the active character shown full-body when taking an action.  
**Status:** Confirmed by project owner.  
**Implication:** Prototype both presentation modes and their transition early. Do not implement the dungeon as a continuous side-scrolling view.

### D-010 — Visual direction
**Decision:** Blend Darkest Dungeon's dramatic illustrated character style with Vermis-inspired unsettling medieval fantasy atmosphere.  
**Status:** Confirmed at direction level. Final asset style and production pipeline remain open. No final artwork is generated in this repository setup.

## Provisional recommendations (not locked)

### P-001 — One adventurer per player
**Recommendation:** Each player controls one character in an expedition; a four-player party has four adventurers.  
**Reason:** Clear cooperative roles and simpler multiplayer control.  
**Status:** Awaiting gameplay validation.

### P-002 — Turn-based combat prototype
**Recommendation:** Prototype turn-based tactical combat first.  
**Reason:** Strong fit for readable class abilities, high-stakes decisions, and deliberate encounter pacing.  
**Status:** Not confirmed; real-time and hybrid remain possible until prototype review.

### P-003 — Server-authoritative online outcomes
**Recommendation:** The server owns character death, combat resolution, loot, extraction, and persistent progression in multiplayer.  
**Reason:** Prevent client-side cheating and duplicate/contradictory outcomes.  
**Status:** Architecture requirement for online release.

### P-004 — Solo-first playable milestone
**Recommendation:** Prove one complete solo expedition before matchmaking.  
**Reason:** Reduces scope and validates the distinctive game loop before adding networking complexity.  
**Status:** Development strategy.

## Open questions

- Combat pacing and exact turn/action model.
- Exact combat camera composition and active character placement.
- Exploration movement, interaction, and room connectivity.
- Whether dungeons are authored, procedural, or mixed.
- Downed state, rescue, and final death timing.
- Gear loss and recovery on character death.
- Multiplayer loot ownership and extraction rules.
- Disconnect/reconnect behavior.
- Recruitment economy, candidate generation, and roster cap.
- Survival meters and resource pressure.
- Account/profile and cross-platform persistence approach.
