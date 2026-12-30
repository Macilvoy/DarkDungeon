# Decision log

## Confirmed direction
- D-001 Defold engine.
- D-002 Browser first, native mobile later.
- D-003 Design for 1–4 players.
- D-004 Persistent roster with first-launch recruitment and explicit selection.
- D-005 Named, customizable characters with classes and skins. Full customization remains unfinished.
- D-006 Company Refuge provides recruitment, roster, equipment, training, supplies, expeditions and memorial access.
- D-007 Solo and party flow includes ready checks and dungeon voting.
- D-008 Death is permanent. A company without survivors can recruit a free replacement.
- D-009 First-person exploration without hands. Rear combat view shows the full active character facing the threat.
- D-010 Illustrated dark medieval fantasy atmosphere. Use external licensed art and existing assets. Avoid generated artwork.
- D-011 Validate gameplay systems and the complete loop before final art and audio production.
- D-012 Portrait-first 720 × 1280 layout with readable text and visible feedback.
- D-013 Forward tile progression with junction choices and a reachable exit. Enemy turns resolve automatically.
- D-014 The seated tavern is the Refuge landing screen. Swipe left for the eleven town destinations and right for the living roster. The GUI requests changes through the application boundary. Keep the existing painted scenes for this pass. Source licensed replacements only after recording usage rights.
- D-015 Expedition choice separates normal exit, mandatory task, and boss finishes. The solo prototype rotates Catacombs normal, sealed-reliquary Catacombs task, and Drowned Chapel boss options; existing saved runs keep their previous finish behavior.
- D-016 Town service actions, service unavailability, XP banking until Hotel rest, and depth-earned F–S town ranks are persistent application rules. Their costs, durations, rank thresholds, capacities, and effects remain provisional.

## Prototype choices
- One adventurer per player, turn-based combat, three classes and eight living roster slots.
- Local party ties are resolved by the leader. Online authority remains future work.
- Emergency retreat currently keeps loot and forfeits objective gold. Final inclusion is open.
- Prices, injury thresholds, stats and rewards require playtesting.
- The 720 × 1280 GUI currently uses two-column service actions, portrait dossier/roster layouts, and existing textures with replaceable fallback silhouettes. These composition and hit-area choices are prototype decisions and still need browser visual review.

## Open decisions
Final combat pacing, downed rescue timing, equipment recovery, multiplayer loot and extraction, reconnect policy, account model, survival meters, final class roster and final balance remain open. The loopback party result bridge, finish modes, and town economy are prototype implementations; validate the gameplay and balance before treating those values as locked.
