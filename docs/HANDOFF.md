# Development handoff

## Current state
The solo portrait prototype connects Refuge services, two handcrafted dungeons, combat, journal, recovery and outcome reports. Saves use schema version 18. Online party rules and intent validation exist locally. Network transport and authoritative sessions remain unimplemented.

## Next milestone
Playtest the HTML5 build at portrait phone and desktop sizes. Check scene seams, text fit, touch targets, combat transitions, save/resume and loss recovery. Capture screenshots of problems and record the engine and browser versions. Refine character appearance and history UI, then review the roadmap for the next feature.

## Design discrepancies
The target exploration flow is forward-only. The prototype exposes emergency retreat between encounters and general room connections at the service level. Decide whether emergency retreat belongs in the final design. Combat pacing and final art remain provisional. Character renaming exists in the service but needs a fuller UI. Online matchmaking is unfinished.

## Codex CLI
Open the cloned repository in a terminal and run `codex` from its root. Codex reads the root AGENTS.md. Start with a task such as “Read AGENTS.md and docs/HANDOFF.md, inspect git status, then work on the next roadmap item.” Use git pull --ff-only to update a clean checkout. Preserve uncommitted work.

## Session notes
Update this file with the branch, completed changes, tests run and remaining issues at the end of each development milestone.
