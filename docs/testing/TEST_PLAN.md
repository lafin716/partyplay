# Test Plan

Run everything: `tools/check_all.sh`.

| Level | What | Where | Status |
|---|---|---|---|
| Unit | envelope/codec, invite parse, LogMask | `packages/protocol/test` | Implemented |
| Unit | GameSession lifecycle, idempotency, input lock, registry, RNG | `packages/game_core/test` | Implemented |
| Unit | deck, shuffle, even deal, pair removal, joker, turn rotation, skip finished, win/lose, validation, duplicate, private filtering | `packages/game_joker/test` | Implemented (T05) |
| Simulation | seeded Joker games 2–8p via GameSession with noise commands; invariants after every step. Default `--games` is 10000 | `packages/game_joker/test/simulation_test.dart`, `bin/simulate.dart` | Implemented (T05); exact pass counts not re-run in this docs pass |
| Unit | SeatManager, join/token/profile, host-only, rate limit | `packages/platform_core/test` | Implemented (T04) |
| Network (in-memory) | concurrent joins, max players, duplicate commands, link drop, reconnect during state changes, duplicate connection, closed room, version mismatch, malformed/oversized, flooding | `packages/platform_core/test` | Implemented (T04). Adversarial suite (T13) Planned |
| Network (real sockets) | ws/wss loopback, pinning, limits, byte budget (ADR-0006), multi-host connect | `packages/transport_websocket/test` | Implemented (T03) |
| E2E | bot CLI: host + N bots over real sockets play full games | `tools/bot` | Implemented (T11); used by T12 and perf |
| Widget | ui_kit components at 320×568 / 412×915, text scale 1.0/1.5 | `packages/ui_kit/test` | Recorded in PROGRESS.md (T07); not re-run here |
| Widget/App | screens, router, joker table | `apps/mobile/test`, `packages/game_joker_ui/test` | Recorded in PROGRESS.md (T09/T10); not re-run here |
| Integration | real app on iOS Simulator + Android emulator vs bot, full Joker game, app as host and as guest | `apps/mobile/integration_test/lan_play_test.dart`, `tools/e2e/run_lan_e2e.sh` | Implemented on simulator/emulator only (T12, 4/4 PASS). Not a device test. The test prints the invite (`PP_INVITE_OUT`) |
| Performance | command latency p50/p95, join time, resync time, memory over long runs | `tools/perf`, results in `tools/perf/results/` | Implemented on localhost loopback only (T14, 2026-12-02 run; all targets met). Not LAN and not device numbers. See below |
| Device | real-device matrix | `DEVICE_COMPATIBILITY.md` | BLOCKED (T18: no physical devices). Unverified |
| Unit (Nearby) | `NearbyPlatform` contract, chunking (30 KiB, header), reassembly, composite host routing (`nb`/`ws`/`lo`), fallback client (`ClientRoute` timeout) | `packages/transport_nearby/test` (15 tests) | Implemented (ADR-0007); `dart test` passes. Fake platform only |
| Unit (invite) | QR param `n` parsing, nearby name pattern, Nearby-only invite without h/p | `packages/protocol/test` (3 tests) | Implemented (ADR-0007) |
| Widget/App (Nearby) | `NearbyRoomNetwork`: host = nb+ws+lo, guest = loopback → nearby → lan | `apps/mobile/test/app/nearby_room_network_test.dart` (4 tests) | Implemented (ADR-0007). Latest run recorded in PROGRESS.md |
| Build (native) | `flutter build apk --debug` and `--release`; `flutter build ios --simulator`; NearbyConnections symbols linked | CI-less local commands | Implemented (build succeeds). Not a device run |
| Device (Nearby) | Nearby discovery, handshake, Android↔iOS interop, permission and Bluetooth-off paths | `DEVICE_COMPATIBILITY.md` (Nearby rows) | BLOCKED (T18). Unverified |

### Performance evidence (loopback, 2026-12-02, `tools/perf/results/2026-12-02-mac-loopback.json`)
- Environment: macOS, 127.0.0.1 only, seed 20261202. These are not LAN or device numbers.
- Join p95: ws 4.93 ms, wss 7.50 ms.
- DRAW_CARD p95: ws 27.11 ms (2p 17.02, 4p 22.62, 8p 28.14), wss 26.19 ms.
- Resync p95: ws 969.57 ms, wss 985.23 ms (target < 2 s on this host only).
- Memory, 200 countdown games with 4 players: ws 80928 → 65536 KiB (-15.3%), wss 92624 → 66976 KiB
  (-29.7%). Snapshot matches 200/200 in both.
- Unverified: the same numbers on phones, over Wi-Fi, or on hotspots.

Last recorded run (coordinator, 2026-12-03): `tools/check_all.sh` passes for all 10 packages. Test counts: protocol 11, transport_core 1, transport_websocket 28, game_core 5, platform_core 65, game_joker 39 (incl. 10k simulation), game_dummy 27, ui_kit 36, game_joker_ui 46, apps/mobile 31 passed + 22 screenshot-only skipped, tools/bot 6, tools/perf 10. These counts were not re-run by the docs pass.

Rules: no feature is DONE without its test evidence in `PROGRESS.md`; unmeasured performance is never claimed.
The status column reflects the last recorded evidence; this docs pass did not re-run any suite.
