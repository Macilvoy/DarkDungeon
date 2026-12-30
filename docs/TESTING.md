# Testing

## Lua
Run from the repository root with Lua 5.1 installed. In PowerShell

```powershell
Get-ChildItem tests/lua/test_*.lua | ForEach-Object {
    lua5.1 $_.FullName
    if ($LASTEXITCODE -ne 0) { throw "Test failed: $($_.Name)" }
}
```

On systems with the lua5.1 command

```bash
set -e
for test in tests/lua/test_*.lua; do lua5.1 "$test"; done
```

The suites cover domain rules, solo flow, application saves, recovery, recruitment, hub, memorial, party protocol and balance. test_portrait.lua simulates GUI nodes and taps and is also invoked by test_dev_controls.lua. The balance simulator runs with lua5.1 scripts/combat_balance.lua.

## Defold
Open game.project and build with Ctrl+B. For browser testing build HTML5 or bundle through Defold. Serve the bundle over HTTP from its directory using python -m http.server 8000 and visit http://localhost:8000.

GitHub Actions runs Lua tests and builds HTML5 on pull requests and pushes to main. Inspect failed job logs and the build diagnostics artifact. CI uses the current stable Defold builder.

## Manual checks
Inspect portrait layouts at 360 × 640 and 720 × 1280. Test recruitment, selection, care, market, movement, combat, extraction, retreat, death and reload. Check text clipping, touch targets, animation, asset loading and browser storage. Record the browser and engine version used.
