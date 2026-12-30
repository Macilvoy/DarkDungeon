# Development handoff

## Mobile playtest on main
The browser prototype uses schema 21. Successful extraction accumulates town depth toward F–S ranks. Town Hall upgrades explicitly raise the roster quota within each rank. Higher ranks strengthen enemies and improve deterministic rare-loot chances. The three illustrated starters lead to naming and the tavern. Swipe left from the tavern for town and right for the roster. The player approved generated art for this redesign. Keep original source packs and the fallback resources.

The party service in server/loopback.py serves the web build and local JSON API together. Run it with --directory pointing at the folder containing index.html. Use separate browser profiles for two clients. Sessions live in server memory. Public online play still needs authentication and durable session authority.

## Verification
Defold 1.14.2 Bob built the wasm-web release with the editor's bundled JDK 25 in an isolated project copy. The working bundle is under build/mobile-stage/web/DarkDungeon. Edge mobile emulation at 360 × 640 exercised starter switching, naming, tavern, map, and Town Hall. Two independent browser contexts joined by code, completed the ready check and reached voting. Repeat after changes to the party entry screen. The automated HTTP tests cover shared expedition actions. Lua tests use fresh Lua 5.1 runtimes via Lupa.

## Remaining work
Play through the full encounter and extraction in two live browsers. Check real touch devices, reconnect after a server restart, town service durations and all three extraction conditions. Rank-specific enemy scaling and rare-loot odds need balance review. Test both telegraphed hazards and confirm players understand that triggering them can cause disease or permanent limb loss. Balance values remain provisional.

## December 30 continuation
The owner is taking over visuals. Leave artwork, layout, styling and animation to them. Earlier interface edits remain in the working tree without visual acceptance. Browser naming and confirmation work is partially integrated. Check browser input and fallback keyboard on device.

Random matchmaking handles duplicate joins and releases unready seats on timeout. A matching timeout releases the client binding. Departed votes no longer count. Passed 16 Lua 5.1 suites through Lupa, 15 Python tests and a Defold wasm-web release build at build/front-end/web/DarkDungeon. This build has not been playtested in a browser. Next verify live reconnect, full party extraction and solo/party rule parity. Keep the server local.

### Touch input follow-up
Reproduced a Lua error on release in Edge touch emulation. Removed the dependency on gui.cancel_animation for pointer release and used gui.clone for individual nodes. Verified starter swipe, Select, browser name submission, hub, roster, town and Town Hall in a 360 x 640 emulated viewport. All 16 Lua 5.1 suites passed with a browser pointer queue regression covering cancellation and repeat swipes. Physical phone testing is still pending. Use build/front-end/web/DarkDungeon for this version.
