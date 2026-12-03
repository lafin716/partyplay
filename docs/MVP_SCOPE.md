# MVP Scope

## In scope (MVP)
- LAN WebSocket transport (ws in debug, wss + pinned ephemeral cert in release), QR join, manual invite paste fallback.
- Lobby: join/leave/kick, ready, profile (nickname: the app caps input at 12 chars, the host trims and caps at 20; avatar is not charset-checked), host close room.
- Seat manager (claim/undo/reorder/reset/confirm), circular order reused across games.
- Game registry with Joker (Old Maid) and a test dummy game ("countdown"). Implemented (`gameRegistryProvider`).
- Joker: secure shuffle, even deal, auto pair removal, left-draw, opaque card handles, finish order, loser.
- Reconnect within 60 s grace (heartbeat 3 s / timeout 10 s), pause/resume, host abort to lobby.
- Card flight animations, SFX, haptics, wakelock during games, settings (sound/haptics/language).
- Tests: unit, 10,000-game simulation, in-memory + real loopback socket network tests, bot CLI, perf tool.

## Definition of done (MVP)
Status as last recorded (see `PROGRESS.md` for evidence).
1. `tools/check_all.sh` green. Status: not re-run in this docs pass (Unverified here).
2. 10,000+ simulated Joker games without invariant violation. Status: simulation exists; counts per PROGRESS.md (not re-run here).
3. Multi-client end-to-end game over real sockets (bot CLI) completes. Status: Implemented (T11).
4. App builds for Android (APK) and iOS (simulator) and a host+client game is played on simulator/emulator. Status: Implemented on simulator/emulator (T12, 4/4 PASS).
5. Docs reflect reality (Implemented / Planned / Unverified). Status: in progress (this pass).
6. Real-device matrix: executed or explicitly marked **Unverified**. Status: BLOCKED (T18); all rows Unverified.

## Out of scope
Backend, accounts, matchmaking, internet play, rankings, friends, chat/voice, IAP, ads, game downloads,
host migration, mid-game joins, sensor-based seat detection, card redistribution after a player drops.
