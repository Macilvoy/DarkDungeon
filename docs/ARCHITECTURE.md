# Technical Architecture

**Status:** Initial direction, subject to prototype validation.  
**Engine:** Defold.  
**First platform:** Browser.  
**Later platform:** Native mobile.

## 1. Architecture goals

- Build a maintainable 2D-first game with two distinct camera/presentation modes.
- Prove a complete solo expedition before investing in online matchmaking.
- Preserve a clean path to 1–4 player online sessions.
- Keep gameplay rules independent of platform-specific input, rendering, persistence, and networking details.
- Make character death, loot, extraction, and progression reliable and idempotent.
- Keep the technical footprint proportionate to a small indie game.
- Do not require Codex or a specific AI coding product.

## 2. Runtime layers

### Presentation layer (Defold)
Owns:
- Hub screens and navigation.
- First-person exploration presentation.
- Combat encounter presentation.
- Camera transitions and animation.
- HUD, menus, inventory, character sheet, and party lobby.
- Audio/visual feedback.

Presentation reads game state and sends player intent. It must not independently grant rewards or authoritatively decide permanent outcomes in online play.

### Gameplay/domain layer (Lua modules)
Owns deterministic game rules:
- Character definitions and derived stats.
- Class and ability definitions.
- Equipment and item rules.
- Dungeon state and interactions.
- Encounter state and combat resolution.
- Status effects and injuries.
- Extraction and outcome calculation.
- Recruitment, progression, and economy rules.

Prefer plain Lua modules and explicit input/output data over coupling all rules to GUI scripts or Defold object URLs. Keep domain functions testable without rendering.

### Application/session layer
Coordinates:
- Current player profile.
- Roster and selected character.
- Hub workflow.
- Party and expedition lifecycle.
- Save/load boundaries.
- Offline/local session now and online session integration later.

### Platform adapters
Isolate:
- Input (keyboard/mouse, later touch/gamepad).
- Local persistence.
- Browser lifecycle and storage.
- Native mobile lifecycle/storage.
- Network transport.
- Clock/randomness where deterministic simulation or testing needs injection.

Game rules should not directly call browser JavaScript APIs or mobile SDK APIs.

## 3. Defold project organization

Suggested growth structure:

```
game.project
main/
  main.collection
  main.script
input/
  game.input_binding
game/
  app.lua
  state.lua
  config.lua
  domain/
    character.lua
    classes.lua
    equipment.lua
    dungeon.lua
    encounter.lua
    combat.lua
    expedition.lua
    rewards.lua
  services/
    recruitment.lua
    roster.lua
    progression.lua
    party.lua
    save_service.lua
  presentation/
    exploration.lua
    combat_view.lua
    camera_transition.lua
    ui_state.lua
platform/
  input.lua
  persistence.lua
  networking.lua
  browser.lua
  mobile.lua
assets/
  characters/
  enemies/
  environments/
  ui/
  audio/
docs/
```

Do not create empty modules before they are needed. This is the intended boundary map, not a demand to build all directories in the first commit.

## 4. Two-mode presentation architecture

Exploration and combat are separate presentation states over shared domain data.

- `EXPLORATION`: first-person forward-facing view; no hands/weapon visible.
- `ENCOUNTER_TRANSITION`: brief transition and state handoff.
- `COMBAT`: encounter camera behind the active adventurer, facing the threat; active character is visible full-body during their action.
- `OUTCOME`: combat resolution and return to exploration, or expedition end.

A presentation state change must not itself change character health, grant loot, or mark death. Domain/session state drives the view.

Exploration content can use illustrated perspective scenes, layered sprites, parallax, lighting, and limited 2.5D depth. Combat can use full-body animated 2D characters or illustrated sprite sequences. The exact rendering technique is a prototype decision; the shared domain model must not depend on it.

## 5. Domain model (initial concepts)

- **PlayerProfile:** account/player identity, progression, roster references, inventory, unlocks.
- **Character:** persistent identity, owner, name, class, appearance, stats, level, experience, conditions, equipment, lifecycle status, history.
- **ItemDefinition:** immutable item template.
- **ItemInstance:** owned instance with rolled properties/condition as applicable.
- **DungeonDefinition:** authored content and rules.
- **ExpeditionSession:** participants, selected dungeon, session state, objective state, seed/version, timestamps.
- **Encounter:** participants, enemy state, turn/action or real-time state (depending on combat decision), resolution.
- **Outcome:** per-character status, loot, rewards, objective result, extraction result.
- **Party:** participants, readiness, selected characters, vote state, leader/ownership rules.

Use stable IDs. Display names and client-provided labels are not identifiers.

## 6. Persistence

### Prototype
Start with local persistence suitable for a browser build. Put it behind a persistence adapter so storage format can change without rewriting domain rules. Version save data and provide a migration path from the first schema.

### Online release
Persistent profile and expedition outcome data move to a trusted backend. Important writes should be transactional:
- Character deployment status.
- Character death.
- Extraction outcome.
- Item transfer/loot ownership.
- Experience and currency grants.

Use idempotency keys or equivalent unique operation IDs so network retries cannot duplicate rewards or apply outcomes twice. Record enough expedition history to investigate disputed outcomes.

Do not store secrets in client code or local save data. Client-side save files are not authoritative for online characters.

## 7. Multiplayer and trust boundaries

Online multiplayer is planned after the solo loop is proven, but the domain model should not assume the client is trusted.

The authoritative service must ultimately own:
- Player/character ownership.
- Party membership and readiness.
- Matchmaking and session creation.
- Dungeon session state.
- Combat validation/resolution.
- Enemy state and random outcomes.
- Character death and rescue rules.
- Extraction and loot calculation.
- Persistent profile updates.

Clients send intents (move/interact/use ability/ready/vote/extract); they do not send authoritative outcomes (damage amount, enemy death, item grant, character revival).

Start with a small, understandable server architecture when multiplayer begins. A single authoritative game/session service and a persistent database are sufficient until concrete scaling needs prove otherwise. Do not prematurely introduce microservices, message brokers, Kubernetes, or fleet orchestration.

Network protocol should be versioned. Design for latency, duplicate delivery, reconnects, stale messages, and server restarts.

## 8. Matchmaking and session lifecycle

Planned high-level lifecycle:
1. Queue or party creation.
2. Match found / party formed.
3. Character selection and validation.
4. Ready checks.
5. Dungeon vote.
6. Session creation.
7. Active expedition.
8. Outcome commit.
9. Return to hub.

Party state and expedition state are separate. A disconnected client must not be able to create a second session or replay an old outcome. Reconnect behavior is a design decision that must be explicit.

## 9. Browser and mobile

Browser is the first target. Native mobile is a later target.

- Keep platform-specific APIs in adapters.
- Use logical resolution and responsive UI layout.
- Abstract input actions rather than binding gameplay directly to keyboard keys.
- Test memory, asset sizes, load time, and frame pacing in browser builds.
- Plan touch targets and safe-area behavior before mobile UI implementation.
- Share account/profile and game rules across platforms if cross-platform persistence is adopted.

The exact backend/account provider and mobile distribution model are intentionally not selected yet.

## 10. Testing strategy

- Pure Lua/domain tests for character rules, combat, status effects, rewards, and outcome resolution.
- Deterministic fixtures/seeds for reproducible encounters.
- Save/load and migration tests.
- Defold build smoke test for every meaningful runtime milestone.
- Browser smoke tests for boot, navigation, save behavior, and viewport handling.
- Multiplayer integration tests later for duplicate messages, reconnect, ownership, race conditions, and authoritative outcomes.

High-risk invariants:
- A dead character cannot be deployed again.
- An outcome can be committed only once.
- Rewards cannot be duplicated by retrying a request.
- A client cannot grant itself items or experience.
- A character cannot belong to two active expeditions simultaneously.
- A stale session cannot overwrite a newer character state.

## 11. Security and operational principles

- Never embed backend credentials or private API keys in the game client.
- Validate all client input on the authoritative service.
- Apply rate limits to account, matchmaking, and session endpoints.
- Keep logs useful but avoid logging credentials or unnecessary personal data.
- Define backup and restore expectations before persistent online progression ships.
- Use simple, observable infrastructure appropriate to expected player count.
