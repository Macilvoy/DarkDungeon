# Development Roadmap

**Status:** Initial roadmap. Milestones are ordered to reduce risk and validate the game's identity early.

## Guiding strategy

Build a complete, small solo expedition first. The first prototype must prove that the first-person exploration view, combat encounter view, character attachment, and permanent consequences work together. Add online multiplayer after that core loop is compelling.

## Phase 0 — Project foundation

- [x] Create repository documentation and design baseline.
- [x] Add minimal Defold bootstrap project.
- [ ] Open and build the project in Defold on Windows.
- [ ] Confirm HTML5 build output and browser launch.
- [ ] Record the tested Defold editor/engine version.

**Exit criteria:** project opens and builds locally; repository structure and design intent are documented.

## Phase 1 — Visual/gameplay prototype

- [ ] Create a first-person exploration test scene with no visible hands.
- [ ] Implement forward-facing camera composition, constrained visibility, and simple interaction.
- [ ] Create a combat scene with the camera behind the adventurer, facing enemies.
- [ ] Show the active character as a complete figure during their action.
- [ ] Implement a clear exploration → combat → exploration transition.
- [ ] Test desktop browser viewport and input.

**Exit criteria:** the two camera modes are recognizable, atmospheric, and technically viable in Defold. Review the prototype before expanding content.

## Phase 2 — Character and hub foundation

- [ ] First-launch recruitment candidate selection.
- [ ] Persistent character identity and naming.
- [ ] Initial class definition and data-driven stats.
- [ ] Basic appearance placeholder/customization data.
- [ ] Character roster and selection.
- [ ] Basic equipment screen and item data.
- [ ] Versioned local save/load.

**Exit criteria:** player can recruit, name, equip, save, reload, and select an adventurer.

## Phase 3 — First complete solo expedition

- [ ] One small handcrafted dungeon.
- [ ] First-person movement/interaction.
- [ ] Doors, one environmental interaction, and one discovery.
- [ ] One or two enemy types.
- [ ] Basic combat actions and readable enemy responses.
- [ ] Loot and objective completion.
- [ ] Extraction/return to hub.
- [ ] Permanent death and memorial record.
- [ ] Replacement recruitment after death.

**Exit criteria:** a player can complete the full recruit → prepare → explore → fight → extract/die → return loop.

## Phase 4 — Depth and replayability

- [ ] Additional class archetypes.
- [ ] Character experience and levels.
- [ ] More abilities, equipment, and consumables.
- [ ] Status effects and injuries.
- [ ] More rooms, enemies, events, and objectives.
- [ ] Meaningful dungeon reward tiers.
- [ ] Hub facility progression.
- [ ] Sound and atmosphere pass.
- [ ] Balance and difficulty iteration.

**Exit criteria:** multiple expeditions offer different decisions and meaningful character progression.

## Phase 5 — Multiplayer foundation

- [ ] Select backend/account/session technology based on current requirements.
- [ ] Define versioned client/server protocol.
- [ ] Player identity and persistent online profiles.
- [ ] Server-authoritative character ownership and roster state.
- [ ] Party creation/invitation and matchmaking queue.
- [ ] Character selection and ready check.
- [ ] Dungeon voting.
- [ ] Authoritative expedition sessions.
- [ ] Multiplayer encounter rules.
- [ ] Disconnect/reconnect and abandonment behavior.
- [ ] Transactional outcome, death, extraction, and loot persistence.
- [ ] Abuse, replay, and duplicate-message tests.

**Exit criteria:** four players can complete an expedition and all character/reward outcomes persist correctly under disconnects and retries.

## Phase 6 — Content, polish, and browser release

- [ ] Finalize art direction and asset pipeline.
- [ ] Replace prototype art with owned/licensed final assets.
- [ ] Additional dungeons, bosses, enemies, and events.
- [ ] Audio, UI, accessibility, and performance pass.
- [ ] Browser compatibility and security testing.
- [ ] Save migration and backup strategy.
- [ ] Closed playtest and balance iteration.
- [ ] Release packaging and deployment.

**Exit criteria:** stable browser release with reliable persistence and multiplayer outcomes.

## Phase 7 — Native mobile

- [ ] Touch input and gesture design.
- [ ] Responsive layouts and safe areas.
- [ ] Mobile asset/performance optimization.
- [ ] Lifecycle, suspend/resume, and reconnect handling.
- [ ] Native platform packaging and store requirements.
- [ ] Mobile QA and release.

**Exit criteria:** native mobile build provides the same core game and account progression with controls suited to touch.

## Current next action

Open `game.project` in Defold on Windows and perform the first native editor build. Then create the two-scene camera prototype before implementing recruitment, content, or online systems.
