# Acceptance criteria

## Solo
- A new player can choose a free candidate, explicitly select them and return to Refuge.
- Every Refuge service has an accessible return path. Stats, costs and owned quantities are legible.
- A selected character can equip, train, heal and launch an expedition. Failed purchases leave the profile unchanged.
- Exploration shows a textured first-person view without hands. Forward choices lead to an exit. Hazards communicate consequences.
- Combat shows a full-body active character, enemy intent, HP and action feedback. Enemy actions resolve automatically.
- Loot can be collected once. Keys and interactions work. Extraction grants objective rewards once.
- Retreat, where exposed in the prototype, requires confirmation and forfeits objective gold. Death removes deployment eligibility and preserves a memorial.
- Reload resumes the active expedition. A failed save rolls back in-memory changes. Recovery uses a valid backup.
- Verify changed screens in Defold or HTML5 at portrait phone and desktop sizes. Check clipping, tap targets and text.

## Online release
Validate ownership, authoritative outcomes, duplicate and stale messages, reconnect and four-player sessions. Complete a real multiplayer playtest before marking online play ready.

## Evidence
Automated Lua tests and HTML5 compilation are required regression checks. Record manual visual checks separately. A successful build alone does not establish visual quality.
