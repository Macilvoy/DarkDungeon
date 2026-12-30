# Dark Dungeon — Game Design Document

**Status:** Prototype design, updated for the portrait solo milestone  
**Purpose:** Shared product definition for the first playable prototype.  
**Audience:** Design, gameplay, art, and engineering.

## 1. High concept

Dark Dungeon is a 2D dark-fantasy cooperative dungeon RPG for 1–4 players. Players recruit and manage a persistent roster of adventurers, prepare expeditions, explore dangerous dungeons, fight enemies, recover rewards, and attempt to return alive.

Characters are not disposable loadout slots. Players name, customize, equip, train, and develop them. If a character dies, that character is permanently lost. The emotional target is the tension of a high-risk XCOM 2 mission: a veteran's death should matter because the player remembers the investment and the history behind that character.

The game combines:
- *Darkest Dungeon*: party/roster management, classes, progression, tactical pressure, and expedition rewards.
- *Fear & Hunger*: oppressive atmosphere, unsettling discoveries, brutal encounters, and consequential survival decisions.
- *Dark and Darker*: equipment preparation, dungeon expeditions, multiplayer grouping, and extraction-oriented risk/reward.
- *XCOM 2*: attachment to developed characters and meaningful permanent losses.
- *Vermis*: bleak, mysterious medieval-fantasy illustration language.

These are inspirations, not specifications to copy. Dark Dungeon must develop its own setting, characters, mechanics, and visual identity.

## 2. Design pillars

1. **Attachment creates stakes.** Characters have names, appearance, class identity, progression, and a persistent history.
2. **Danger is communicated, not arbitrary.** Players should be able to read clues and make informed but difficult decisions.
3. **Every expedition asks for commitment.** Supplies, equipment, health, information, and time are limited.
4. **Survival is an achievement.** Returning alive with loot is meaningful even when the main objective is incomplete.
5. **Cooperation creates both strength and responsibility.** Party members can help one another, but shared danger and individual loss remain real.
6. **Atmosphere supports mechanics.** Camera, lighting, sound, interface, and encounter pacing reinforce vulnerability.

## 3. Player experience and session loop

### Hub

The hub is the persistent management space. Its initial functions:
- Recruit new adventurers.
- View and manage the character roster.
- Inspect character class, attributes, traits, level, injuries, and history.
- Rename and customize supported appearance options.
- Equip weapons, armor, accessories, and consumables.
- Train or improve characters.
- Manage storage and expedition resources.
- Upgrade the Training Hall, Blacksmith, Infirmary, and Recruitment Hall to improve training costs, equipment/supply prices, injury treatment, and recruitment costs. Facility effects are provisional and should remain readable and modest.
- Visit a memorial for fallen adventurers. Each record preserves the adventurer's trait, final attributes and health, equipment, injuries, cause of death, dungeon, room, enemy (when applicable), and expedition history.
- Select solo or multiplayer expedition.

The first launch begins with recruitment. The player chooses and names one of three free candidates, then explicitly selects that adventurer. Later recruits cost 50 gold; the active roster starts capped at eight living adventurers. Candidate names and quirks rotate deterministically. These are provisional prototype rules for testing, not locked balance.

The current town prototype provides a Sanitarium for health and temporary-condition care, Tavern and Chapel for stress and quirk relief, Blacksmith equipment purchase/sale/upgrade, Guild stat and skill training, Hotel rest, a Nomad Wagon for trinkets and artifacts, a Market for supplies, Town Hall capacity upgrades, and a Graveyard memorial. Service use can make an adventurer unavailable for a short duration and clears the selected leader; recovery uses an injected clock. Hotel rest realizes banked expedition experience and stress recovery. These services, restrictions, durations, prices and rank quotas are provisional.

### Expedition

1. Choose solo or create/join a party.
2. Select one character per player for the initial multiplayer model (provisional).
3. Ready up in the party lobby.
4. Select a dungeon. In groups, players vote; ties are resolved by a transparent deterministic rule or random selection (to be decided).
5. Load the expedition and explore.
6. Encounter enemies, hazards, discoveries, and objectives.
7. Continue forward through dungeon tiles, choose a passage only at junctions, and satisfy the selected finish condition before extraction.
8. Resolve character outcomes, loot, experience, and persistent changes.
9. Return to the hub and prepare again.

### Repeat loop

Recruit → prepare → group → choose destination → explore/fight → extract or fail → resolve permanent consequences → improve the roster/hub → repeat.

## 4. Camera and presentation — defining requirement

The game uses two distinct gameplay camera modes. This replaces the earlier side-view/side-scrolling exploration proposal.

### 4.1 Exploration: first-person view

- The camera represents the active adventurer's eyes and looks forward into the environment.
- No visible hands, weapons, or first-person arms.
- The player sees the corridor, room, doorway, object, or threat in front of them.
- Composition should feel claustrophobic, oppressive, and menacing rather than like a wide tactical map.
- Visibility is intentionally constrained by architecture, darkness, fog, light sources, and sightlines.
- Environmental clues, distant movement, silhouettes, sound, and subtle animation foreshadow danger.
- Exploration should make the player feel physically present and vulnerable.
- Interaction prompts should be diegetic or restrained; avoid filling the view with conventional HUD clutter.

The desired reference is the first-person fantasy presentation in the article/video reference supplied by the creator, but without visible hands. The target is an unsettling first-person dungeon perspective, not a direct recreation of another game's assets or scenes.

### 4.2 Combat: encounter view

- Combat transitions into a dedicated encounter composition inspired by the battle presentation of *Fear & Hunger*.
- The camera is positioned behind the adventurer and faces what is in front of them: the threat/enemy side of the encounter.
- The active adventurer is visible as a complete character, not just a first-person weapon or hands.
- When a character takes an action, that character receives clear visual focus and performs the action.
- Enemies must remain visually readable; attack intent, damage, status effects, and action results need clear feedback.
- The active character's class, equipment, injuries, and appearance should be visible enough to reinforce player attachment.
- The switch into combat should be a deliberate dramatic beat; returning to exploration should restore the first-person viewpoint.

Exact camera angle, perspective distortion, party arrangement, enemy layout, and animation style will be proven in an early visual prototype.

### 4.3 Art direction

- 2D-first production approach with layered depth and carefully composed perspective scenes; use 2.5D techniques only where they materially improve depth or lighting.
- Dramatic illustrated character art inspired by the mood and silhouette language of *Darkest Dungeon*.
- Bleak, mysterious, medieval illustration influence from *Vermis*.
- Restrained palette, strong silhouettes, worn materials, deliberate negative space, and selective high-contrast effects.
- Avoid generic glossy fantasy, excessive UI decoration, and bright saturated environments.
- No final generated artwork is being created as part of this repository setup. Placeholder art is acceptable for prototypes.

## 5. Characters and roster

### Character identity

Each persistent character should support:
- Unique persistent ID.
- Player ownership.
- Name chosen or edited by the player.
- Class.
- Appearance/skin configuration.
- Base attributes and derived combat statistics.
- Level and experience.
- Equipped items and inventory references.
- Abilities.
- Traits/quirks (later milestone).
- Injuries/conditions (later milestone).
- Recruitment origin and expedition history.
- Lifecycle status: available, deployed, dead, or other explicitly modeled state.

Names and cosmetic appearance must not affect server authority or be trusted as identifiers.

### Initial class candidates

The following are candidate archetypes, not a locked launch roster:

- **Knight:** durable frontline defender; protection and reliable melee.
- **Rogue:** mobility, precision, traps, and opportunistic damage.
- **Cleric:** healing, protection, and supernatural resistance.
- **Occultist:** curses, rituals, and high-risk supernatural abilities.
- **Ranger:** ranged damage, scouting, and hunting utility.
- **Barbarian:** aggressive melee damage and high-risk attacks.

Start with a smaller class subset for the first playable build. Class identity should come from distinct decisions and abilities, not just different numerical bonuses.

### Initial class abilities (prototype)

Each initial class has one distinct ability usable once per encounter. These are prototype mechanics for testing class identity and turn economy; numerical values and final presentation remain provisional.

- **Knight — Shield Bash:** deals bonus melee damage and guards against the next enemy attack if the enemy survives.
- **Rogue — Precision Strike:** deals bonus damage and ignores the enemy's Brace defense.
- **Cleric — Restorative Prayer:** restores health, cleanses Bleeding, or wards against the next attack when no healing or cleansing is needed.

Abilities consume the adventurer's action. Usage is stored in encounter state and survives expedition save/resume. The system is data-driven so later classes can provide different effects without embedding class checks in the combat resolver.

### Traits

Every newly recruited adventurer receives one persistent defining trait. Traits are visible on recruitment candidates and remain attached to the character. The initial data-driven pool includes neutral, defensive, resilient, aggressive, frail, resolute, and cunning traits; each modifies a small set of base attributes. Recruitment assigns traits deterministically by candidate cycle so candidate pools remain reproducible across saves. Trait modifiers stack with level progression and equipment, while the trait itself cannot currently be rerolled or changed. Values are provisional.

### Recruitment

The first launch presents a free choice of starting adventurer and class. The player explicitly selects that adventurer from the roster before deployment; recruitment never silently chooses the active character. Additional hires cost 50 gold before Recruitment Hall discounts while at least one adventurer survives. If the entire company is lost, one emergency replacement recruit is free so a run can continue. A successful hire returns the player to roster selection (or the Refuge if their current selection remains valid). Candidate rotation and roster limits remain provisional.

### Progression and attachment

Characters may gain experience, levels, class abilities, equipment specialization, traits, and cosmetic options. Their expedition history records recruitment, deployment, level-ups, extraction, retreat, and death. A memorial preserves each fallen character's cause of death, dungeon, expedition identifier, and recorded history without restoring them to active play.

## 6. Permadeath, injury, and expedition outcomes

### Injuries (prototype)

Surviving an expedition while at or below one quarter of maximum health causes the adventurer to return Wounded. Wounded reduces maximum health by 4 until treated. Duplicate Wounded injuries do not stack. Treatment is available in the hub for a provisional 30 gold and restores maximum health but does not heal current health. Injury state and treatment history persist across saves. The Bone Ossuary shelf warns that triggering it can crush an arm; the Drowned Chapel latch warns that its contaminated needle can cause Infection. Both hazards can be disarmed with a kit. Lost limbs are permanent and cannot be treated; Infection is treatable at the Sanitarium. The threshold, penalty, and cost are provisional balance values.

### Permadeath

- A confirmed dead character is permanently unavailable for future play.
- Death removes the character from the active roster and prevents revival through ordinary progression systems.
- Their memorial record may remain.
- Character death and reward resolution must be idempotent: retries or duplicate messages cannot duplicate rewards or reverse death.
- A failed expedition does not automatically imply every deployed character dies. Outcomes must be resolved per character according to explicit rules.

### Downed state and rescue

A provisional design is to distinguish a downed/critical state from final death. Teammates may have a limited opportunity to stabilize, rescue, or extract a downed character. The rules, time window, and whether revival is possible during combat are not yet locked.

### Equipment loss

The fate of equipment on death is an open decision. Options include loss, recoverable corpse/container loot, or partial recovery. The chosen rule must be clear before an expedition begins and must not permit duplication.

### Expedition outcomes

At minimum:
- Successful objective + extraction.
- Partial objective + extraction.
- Retreat/escape.
- Character death.
- Total party failure.
- Disconnect/abandonment resolution in multiplayer.

The game should reward survival and meaningful accomplishments without making every failed objective a total loss.

## 7. Dungeon exploration and content

Dungeon exploration is a forward-moving stack of tiles. The adventurer always advances toward the dungeon exit; the path may pass through corridors, rooms, encounters, hazards, and junctions. A junction offers a choice between forward passages, while optional branches rejoin the route toward the exit. The target flow moves forward to an end-of-dungeon extraction. The prototype also offers emergency retreat between encounters through the journal. The initial implementation may use handcrafted tile sequences; procedural generation is not a prerequisite for the first playable build.

Possible interactions:
- Doors, locks, keys, and hidden passages.
- Traps and environmental hazards.
- Chests, caches, and relics.
- Altars, rituals, and cursed objects.
- NPCs, prisoners, and remnants of previous expeditions.
- Secret rooms and optional objectives.
- Environmental puzzles and mechanisms.

Possible objectives:
- Retrieve an artifact.
- Defeat a named enemy or boss.
- Rescue someone.
- Destroy or activate an object.
- Recover a missing expedition's remains.
- Gather a rare resource.
- Explore and map a dangerous region.

Initial thematic dungeon candidates:
- **Catacombs:** undead, tombs, narrow corridors, and traps.
- **Drowned Chapel:** submerged sacred spaces, a bell keeper, and a drowned priest guarding a bell that must be silenced.

The first Catacombs systems fixture has a provisional primary objective: defeat the Grave Watcher in the Flooded Crypt. An optional branch through the Forgotten Cells is guarded by a Cell Warden. Defeating the Warden and freeing a surviving prisoner are separate objectives; their rewards are granted only after extraction. Its prototype reward is 25 gold, granted only when the adventurer extracts. The crypt also contains a key that unlocks the sanctum door; the key is consumed when used. An optional route through the Bone Ossuary leads to a Bone Archer guarding an iron sword. A telegraphed collapsing bone shelf blocks looting and departure until resolved: a purchased disarm kit safely disarms it, or the player can trigger it and take environmental damage. The Bone Ossuary is an optional forward branch that rejoins the route toward the exit; the player cannot retreat from the exploration flow. The side encounter can be skipped. Recovering the iron sword completes a provisional optional item-recovery objective; its 10-gold reward is granted only after extraction. The Sanctum contains a Whispering Reliquary; interacting with its seal completes an optional objective worth 15 gold on extraction. These objective, reward, hazard, and lock rules are placeholders for playtesting, not locked economy or combat balance. The Drowned Chapel prototype begins in the Flooded Narthex, where a Poison Needle Latch can be disarmed or triggered. Triggering it damages the adventurer and carries Poison into the next encounter. It then passes through the Sunken Choir guarded by a Bell Keeper, and ends in the Drowned Sanctuary with the Drowned Prior and a one-time bell-silencing interaction. Exploration, keeper defeat, prior defeat, and bell silencing grant separate rewards only after extraction.
- **Blighted Village:** disease, abandoned homes, and hostile inhabitants.
- **Sunken Temple:** occult threats, rituals, and curses.
- **Forgotten Mine:** subterranean creatures, unstable tunnels, and valuable materials.

These are placeholders for setting development, not confirmed final locations.

## 8. Combat

Combat is a distinct mode with the encounter camera described above. The current prototype uses turn-based combat. Final pacing remains open to playtesting. A turn-based tactical model is the current recommended prototype because it supports deliberate decisions, readable class roles, and high-stakes consequences, but real-time or hybrid alternatives remain open until the combat prototype is reviewed.

Combat systems to explore:
- Class-specific actions and abilities.
- Weapon and armor properties.
- Enemy intent and readable telegraphs.
- Positioning or target selection appropriate to the chosen camera model.
- Damage types, armor, resistances, and critical effects.
- Bleeding, poison, infection, curses, and other conditions.
- Injuries and lasting consequences.
- Limited healing and consumables.
- Enemy behavior patterns and boss mechanics.

The current combat fixture gives the Grave Watcher a heavy-strike/strike sequence and the Bone Archer an aimed-shot/strike/brace/poison-shot sequence. Enemy intent is visible before the action. Guard consumes the player's action and halves the next incoming hit; a bracing enemy deals no damage that turn but halves the next player hit. An unguarded aimed shot can inflict Bleeding, which deals one damage at the start of each of the next two player actions. A Bandage both heals and clears Bleeding; guarding prevents the effect. The Bone Archer can also telegraph a poison shot that inflicts Poison for three player actions; an Antidote clears Poison but does not heal, while a Bandage does not cure it. Guarding prevents the poison application. These are provisional tactical rules, not a final pacing commitment. A deterministic balance sweep compares both encounters across the three initial classes, five equipment loadouts, three starting-health levels, zero-to-two bandages, Bleeding/cleansing behavior, and a guard-response strategy (810 scenarios). Its purpose is to expose extreme outcomes and regressions, not to declare final balance.

## 9. Survival and supplies

Potential expedition supplies:
- Food and water (if hunger/thirst are included).
- Light sources.
- Healing items and bandages.
- Antidotes and disease treatment.
- Keys, tools, and ritual components.
- Ammunition or class-specific consumables.

Supply pressure should create decisions, not busywork. The exact survival meters and their frequency need prototype testing before they become permanent systems.

## 10. Loot, economy, and hub progression

Potential rewards:
- Currency.
- Weapons, armor, accessories.
- Consumables.
- Crafting materials.
- Relics and unique items.
- Recruitment resources.
- Facility upgrade materials.
- Cosmetic unlocks.

Reward categories should support distinct goals: character survival/progression, roster recovery, equipment improvement, and long-term hub development. Avoid an economy that makes permanent death trivial to bypass.

Hub facilities may include recruitment, training, storage, crafting, healing/recovery, and memorial services. Facility upgrades should unlock options and choices rather than only increase numbers.

## 11. Multiplayer

### Scope

- 1–4 players per expedition.
- Solo play is a first-class mode, not merely multiplayer with missing players.
- Provisional model: each player brings and controls one adventurer.
- Party matchmaking should evoke the discovery/social feeling of *Dark Souls*, while using a reliable session-based online system rather than imitating its networking implementation.

### Party flow

1. Player chooses solo or multiplayer.
2. Player creates/joins matchmaking or an invite-only party.
3. Each player selects an available character.
4. Party enters a preparation lobby.
5. Each participant marks ready.
6. Party chooses a dungeon through voting.
7. A tie is resolved by a documented rule.
8. Server creates/starts the expedition session.
9. Players explore and resolve encounters.
10. Server commits outcomes and returns survivors/rewards to persistent profiles.

### Cooperative rules to decide

- Downed player rescue and final death timing.
- Whether a disconnected player can reconnect.
- How a disconnected character behaves while absent.
- Loot ownership, sharing, and trading.
- Whether all surviving players must extract together.
- Final review of the provisional party dissolution and leader-transfer rules.
- AFK and abandonment handling.

The server must resolve these rules consistently. Clients must not be able to claim a successful extraction, revive a dead character, or grant themselves loot.

## 12. Platforms and accessibility

- First target: browser game.
- Engine: Defold.
- Development environment: Windows.
- Later target: native mobile app.
- Use input abstraction for keyboard/mouse and touch.
- Design interfaces to scale across desktop and mobile aspect ratios.
- Keep gameplay rules independent of platform-specific APIs.
- Consider reduced-motion, readable text, scalable UI, and remappable controls as the interface matures.

## 13. First playable scope

The first playable build should validate the distinctive game experience rather than attempt the whole roadmap.

Required:
- Defold boot and browser build.
- Basic hub shell.
- First-launch recruitment with a small candidate set.
- One playable class initially, with data-driven room for more.
- Character identity, name, and placeholder appearance.
- Basic equipment selection.
- One small handcrafted dungeon.
- First-person exploration camera with no hands.
- One transition into the combat presentation.
- One complete adventurer model/sprite placeholder visible during their action.
- One or two enemy types.
- A small set of combat actions.
- Basic loot and extraction.
- Persistent local prototype save.
- Permanent character death and a replacement recruitment flow.

Not required for this milestone:
- Online matchmaking.
- Full roster of classes.
- Procedural dungeon generation.
- Complex facility upgrades.
- Full crafting/economy.
- Final art and audio.
- Native mobile release.

## 14. Success criteria

A prototype is successful when a new player can:
1. Launch the browser build.
2. Recruit and name a first character.
3. Equip the character.
4. Enter a dungeon.
5. Experience the first-person exploration atmosphere.
6. Trigger a combat transition and understand the encounter composition.
7. Make a consequential combat decision.
8. Extract with a reward or lose the character.
9. Return to the hub and see the persistent outcome.
10. Understand why they want to prepare another expedition.

The strongest validation question is: does the player care when their adventurer is in danger?

## 15. Open design decisions

These must be tested or agreed before their implementation becomes a hard dependency:
- Final combat pacing after testing the turn-based prototype.
- Exact combat camera angle and encounter layout.
- Detailed interaction timing and presentation within forward-only exploration.
- Whether the dungeon is continuous, room-based, or a hybrid.
- Downed/rescue rules and final death timing.
- Equipment loss/recovery on death.
- Loot ownership and extraction rules in multiplayer.
- One character per player versus player-controlled mini-parties.
- Final review of the provisional leader tie-break rule.
- Recruitment candidate generation, costs, and roster cap.
- Which survival meters are fun rather than tedious.
- Local save and online account model.


## Portrait milestone
New companies browse three full-height portraits, select one and confirm a name. The tavern is the landing screen. Swipe right to inspect and select living adventurers, or left to visit town. Only an available selected adventurer can depart. The eleven town destinations replace the earlier service board.


The current solo portrait interface includes recruitment, explicit roster selection, a leader dossier, equipment, training, care, supplies, buildings, memorial, expedition choice, exploration, combat, journal and outcome screens. The Refuge presents company state before services and the next expedition action. Recruitment remains a three-candidate first choice; a living roster is capped at eight. These are implemented prototype values and flows, not final balance commitments. GUI actions route through the application and service layer; display state does not award expedition rewards. Existing textures and replaceable silhouettes are composition aids, not a commitment to final art. See [Company Refuge](COMPANY_REFUGE.md), [Characters](CHARACTERS.md) and [Playable portrait interface](PLAYABLE_PORTRAIT_UI.md) for current details.

The solo expedition selector offers rotating Catacombs normal, Catacombs task (seal the reliquary), and Drowned Chapel boss (defeat the Drowned Prior) modes. Normal requires reaching the exit. Task and boss modes keep extraction unavailable until their required objective is complete. Existing saved runs retain their prior exit behavior. Successful extraction accumulates depth toward provisional F through S thresholds. Each rank sets a roster quota that requires explicit Town Hall upgrades; rank also increases enemy stats and deterministic rare-loot chances. Active services, banked experience, accumulated town depth and party binding are persisted in schema 21.

Automated portrait checks cover simulated button taps, two-axis viewport bounds, button hit-area overlap, non-nil GUI colors, dossier navigation and the maximum roster. They do not establish actual font fit, contrast, layering or input feel in a browser. Browser review remains pending.
The reference canvas is 720 × 1280. Company Refuge provides visible access to management and expeditions. See [UI and UX](UI_UX.md), [Player flow](PLAYER_FLOW.md) and [Art direction](ART_DIRECTION.md) for screen and asset requirements. Use licensed external art and existing assets without generating artwork.
