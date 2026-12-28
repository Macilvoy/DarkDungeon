# Decision Log

This file records decisions that materially affect design and architecture. Proposed choices remain explicitly provisional until reviewed.

## Confirmed direction
- **D-001 Engine:** Defold. Confirmed.
- **D-002 Platform order:** Browser first; native mobile later. Confirmed.
- **D-003 Player count:** Design for 1–4 players. Confirmed.
- **D-004 Persistent roster:** First launch recruits a first character; players later expand the roster and select expedition characters. Confirmed.
- **D-005 Classes/customization:** Characters have classes and can be customized, including names and appearance. Exact class roster remains open.
- **D-006 Hub:** Persistent hub supports equipping, training, upgrades, and roster management. Confirmed at concept level.
- **D-007 Party flow:** Solo or multiplayer party; players ready up, then vote on a dungeon when grouped. Confirmed at concept level; matchmaking and tie rules remain open.
- **D-008 Permadeath:** Character death is permanent and requires replacement recruitment. Confirmed.
- **D-009 Camera modes:** First-person exploration with no visible hands/weapons; separate combat encounter view behind the active adventurer, facing the threat, with the active character shown full-body. Confirmed.
- **D-010 Visual direction:** Dramatic illustrated dark fantasy blended with unsettling medieval fantasy atmosphere. Confirmed at direction level.
- **D-011 Systems before visuals:** Defer all visual and audio production until gameplay systems and the complete loop are implemented and validated. Use plain data and automated tests in the meantime. Confirmed by project owner.

## Provisional recommendations (not locked)
- **P-001 One adventurer per player:** Recommended; awaiting gameplay validation.
- **P-002 Turn-based combat:** Possible prototype direction; not confirmed and must not become a hard architectural dependency.
- **P-003 Server-authoritative outcomes:** Required architecture for online release.
- **P-004 Solo-first:** Prove one complete solo expedition before matchmaking.

## Open questions
Combat pacing; dungeon topology and exploration movement; downed/rescue and final death timing; gear loss/recovery; multiplayer loot/extraction; disconnect/reconnect; recruitment economy and roster cap; survival meters; account/profile model; dungeon vote tie resolution.
