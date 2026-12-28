# Contributing and local development

## Required tools

- Windows 10/11 for the initial development workflow.
- Current stable Defold editor: https://defold.com/download/
- Git for Windows.
- A GitHub account with access to https://github.com/Macilvoy/DarkDungeon.

Codex is not required or part of this workflow.

## Open and run

1. Clone the repository:
   `git clone https://github.com/Macilvoy/DarkDungeon.git`
2. Open `game.project` from the repository root in Defold.
3. Use Defold's **Project → Build** / **Project → Build and Run** commands.
4. The initial bootstrap should start and print a short startup message in the console. Escape requests application exit.

The starter project deliberately has no external art, audio, network service, or third-party runtime dependency.

## Browser build and testing

- In Defold, use **Project → Build HTML5** for a quick local browser test.
- For a distributable build, use **Project → Bundle…** and select **HTML5**.
- Serve the resulting bundle over HTTP when testing it outside the editor. For example, open PowerShell in the exported bundle directory and run:
  `python -m http.server 8000`
  Then visit `http://localhost:8000`.
- Do not test an HTML5 bundle by opening `index.html` directly with a `file://` URL. Browser loading of WebAssembly and related resources requires an HTTP server.

## Working agreements

- Keep changes focused and commit-sized.
- Update the GDD when player-facing rules change.
- Update the architecture document when module boundaries, persistence, networking, or platform strategy change.
- Update the roadmap when milestones or acceptance criteria change.
- Record decisions that materially constrain future work in `docs/DECISIONS.md`.
- Do not commit secrets, API keys, credentials, local save files, generated build output, or private player data.
- Prefer complete, runnable features over disconnected snippets.
- Keep platform-specific behavior behind adapters; gameplay rules must not depend directly on browser or mobile APIs.
- Preserve Windows as the current development environment while keeping the project portable.
- Use temporary placeholder art only where needed. Do not treat placeholders as final visual direction.

## Pull requests and validation

Every push to `main` and every pull request runs the GitHub Actions workflow `.github/workflows/defold-build.yml`. It downloads the current stable Defold Bob builder, resolves project dependencies, compiles the resources, and bundles the HTML5 target. Treat a failed workflow as a blocking project-build failure; inspect its job log and the `defold-html5-build-diagnostics` artifact before considering the change ready.

The automated build is an editor-independent compile/package check. It does not replace visual playtesting in the Defold editor or browser.

Before merging a gameplay change:
- Build the project in Defold.
- Test the changed flow manually.
- Test at the intended browser viewport(s) when web-facing behavior changes.
- Check that a character death, reward, or extraction cannot be applied twice.
- Update relevant documentation.

Multiplayer/server changes additionally require tests for duplicate messages, reconnects, stale sessions, and malicious client claims before they are considered release-ready.

## Asset policy

Track source assets and runtime-ready assets when licensing permits. Keep a short source/license note for externally sourced assets. Do not add generated final artwork to this repository until the art direction and asset ownership are clear.
