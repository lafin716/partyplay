# Project Progress

Last Updated: 2026-12-03
Overall Progress: 96.07%

## Status

- TODO
- IN_PROGRESS
- BLOCKED
- REVIEW
- DONE

## Summary

| Epic | Weight | Progress | Status | Owner |
|---|---:|---:|---|---|
| Foundation | 1 | 100% | DONE | leader |
| Network | 2 | 100% | DONE | agent-net |
| Platform | 3 | 100% | DONE | agent-platform |
| Games | 2 | 100% | DONE | agent-games |
| UI | 1 | 100% | DONE | agent-ui |
| App | 3 | 100% | DONE | leader |
| Integration | 2 | 100% | DONE | leader |
| Stabilization | 2 | 75% | BLOCKED | leader |
| Review | 1 | 100% | DONE | reviewer |
| Docs | 1 | 100% | DONE | leader |
| Nearby | 2 | 85.71% | BLOCKED | leader |

## Tasks

| ID | Epic | Task | Owner | Complexity | Model | Reasoning | Status | Progress | Depends On | Validation |
|---|---|---|---|---|---|---|---|---:|---|---|
| T01 | Foundation | Contracts: protocol, transport_core, game_core | leader | HIGH | opus (inherited) | high | DONE | 100% | - | PASS: dart test protocol 11, transport_core 1, game_core 4; analyze clean |
| T02 | Foundation | Docs bootstrap: AGENTS, MASTER_PLAN, architecture, protocol, ADRs | leader | MEDIUM | opus (inherited) | medium | DONE | 100% | T01 | PASS: all 15 required docs + 4 ADRs present (file check), each with Implemented/Planned/Unverified status; MESSAGE_SPEC/STATE_SYNC match `protocol` code; protocol 11/11 + game_core 4/4 still green after LogMask/doc edits |
| T03 | Network | transport_websocket: ws/wss host+client, TLS pinning, interface selection, limits | agent-net | HIGH | opus (inherited) | high | DONE | 100% | T01 | PASS: leader re-ran `dart analyze` (no issues) + `dart test` 26/26 in packages/transport_websocket (ws/wss pinning, limits, interface selection); ADR-0004 present. Real-device NIC/TLS behaviour Unverified (T18) |
| T04 | Platform | platform_core: RoomHost/RoomClient, seats, lobby, heartbeat, reconnect | agent-platform | CRITICAL | opus (inherited) | high | DONE | 100% | T01 | PASS: leader re-ran `dart analyze` (no issues) + `dart test` 49/49 in packages/platform_core (join/token/ROOM_FULL, seats, full game + private isolation, NOT_YOUR_TURN/STALE_TURN/dup commandId, pause/resume/grace/heartbeat, close); protocol 11/11 still green; lib has no Flutter/concrete-game imports; ADR-0005 present |
| T05 | Games | game_joker engine + invariants + 10k simulation | agent-games | HIGH | opus (inherited) | high | DONE | 100% | T01 | PASS: leader re-ran `dart analyze` (no issues) + `dart test` 39/39 in packages/game_joker incl. 10,000-game simulation (no invariant failures) and handle-order tests (handles shuffled per generation, JOKER_RULES §1.3 updated) |
| T06 | Games | game_dummy test game module | agent-games | LOW | opus (inherited) | low | DONE | 100% | T01 | PASS: leader re-ran `dart analyze` (no issues) + `dart test` 27/27 in packages/game_dummy (countdown engine, invariants, simulation); lib imports only game_core |
| T07 | UI | ui_kit design system + SFX/haptics service + synthesized sounds | agent-ui | MEDIUM | opus (inherited) | medium | DONE | 100% | T01 | PASS: leader re-ran `flutter analyze` (no issues) + `flutter test` 31/31 in packages/ui_kit (WCAG contrast, SFX format, no overflow at 320x568/412x915 x text 1.0/1.5, 48dp targets); docs/design/DESIGN_SYSTEM.md present. Visual screenshot review deferred to T16; device audio/haptics Unverified |
| T08 | App | App shell: DI (Riverpod), go_router, l10n ko/en/vi, settings, secure storage, permissions | leader | HIGH | opus (inherited) | high | DONE | 100% | T04,T07 | PASS: apps/mobile `flutter analyze` no issues + `flutter test` 19 passed/1 skipped (kicked-reason test skipped pending T19); `flutter build apk --debug` built app-debug.apk; `flutter build ios --debug --no-codesign` built Runner.app (exit 0); ADR-0002 Android toolchain amendment. Device permissions/lifecycle Unverified (T12/T18) |
| T09 | App | Screens: splash, home, create, scan, profile, lobby, players, seats, game select, rules, ready, reconnect, result, replay, settings | leader | HIGH | opus (inherited) | high | DONE | 100% | T08 | PASS: all 16 required screens implemented on ScreenFrame/ui_kit; `PP_SHOTS=1 flutter test test/screens` renders 22 states x 4 sizes (360x640, 393x852, 412x915, 600x960) to /tmp/pp_shots, leader inspected them; UI-review majors fixed (keepAll Korean wrapping, selected-game state, result hero/rank rows, game AppBar+TurnBanner, Joker compact mode <720dp, profile compact preview); `tools/check_all.sh` all 10 packages ok. Final independent visual re-review = T16 |
| T10 | Games | game_joker_ui: table, card animations by eventId, haptics, SFX | agent-ui | HIGH | opus (inherited) | high | DONE | 100% | T05,T07 | PASS: leader re-ran `flutter analyze` (no issues) + `flutter test` 46/46 in packages/game_joker_ui (perspectives, eventId dedupe, snapshot-only render, opponent-face privacy, no overflow 320x568/412x915 x text 1.0/1.5, 2/4/8 players); no changes outside the package. Device haptics/audio/animation feel Unverified |
| T11 | Integration | Bot CLI + end-to-end full game over real WebSocket (host + bots) | agent-platform | HIGH | opus (inherited) | high | DONE | 100% | T03,T04,T05 | PASS: leader re-ran `dart test` in tools/bot: 6/6 (2p + 8p Joker over real ws with snapshots matching host, countdown over wss, duplicate commandId, reconnect after kill) in ~2m16s |
| T12 | Integration | Phase 0/3 POC on iOS Simulator + Android emulator (host and join) | leader | HIGH | opus (inherited) | high | DONE | 100% | T09,T10,T11 | PASS: `tools/e2e/run_lan_e2e.sh` real app vs bot over real LAN ws, full Joker game to result, 4/4 exit 0: iOS Sim guest (6 draws, host snapshot match 1/1), iOS Sim host (4 draws), Android emu guest via 10.0.2.2 (9 draws), Android emu host via adb forward (12 draws); logs /tmp/pp_e2e. Camera QR, phone-to-phone Wi-Fi, permission prompts Unverified (T18) |
| T13 | Stabilization | Network fault + security tests (dup cmds, reconnect, malformed, flood, version) | leader | HIGH | opus (inherited) | high | DONE | 100% | T11 | PASS: platform_core 65/65 incl. join_test (PROTOCOL_VERSION_MISMATCH, MALFORMED_MESSAGE, UNKNOWN_MESSAGE_TYPE, oversized frame, same-device re-JOIN rejected), fault_test RATE_LIMITED, game_test dup commandId, reconnect_security_test (SESSION_MISMATCH, bad/rotated token, queued cmd on replaced conn dropped, join after close refused), lifecycle_test (grace/heartbeat/close revokes credentials); transport_websocket 28/28 (8 MB frame cut at socket byte budget, flood rateLimited, wrong TLS fingerprint); tools/bot 6/6 (reconnect after kill over real ws). Host process kill on device Unverified (T18) |
| T14 | Stabilization | Perf measurement tool (command latency p95, join, resync) + recorded numbers | leader | MEDIUM | opus (inherited) | medium | DONE | 100% | T11 | PASS: tools/perf analyze clean + 10/10 tests; full run tools/perf/results/2026-12-02-mac-loopback.json passed=true, targetsMet=true: join p95 ws 4.93 ms/wss 7.5 ms (<3000), DRAW_CARD p95 ws 27.11 ms (8p 28.14)/wss 26.19 ms (<100), resync p95 ws 969.57/wss 985.23 ms (<2000), 200 countdown games RSS ws 80.9->65.5 MiB, wss 92.6->67.0 MiB, 200/200 snapshot match. Localhost loopback only; LAN/device latency and 60 FPS Unverified (T18) |
| T15 | Review | Independent code/security review of platform + transport + joker | reviewer | HIGH | opus (inherited) | high | DONE | 100% | T11 | PASS: independent reviewer found 2 HIGH/5 MEDIUM/6 LOW/5 NIT; fixed+tested: frame buffered before size check (ByteCappedSocket, ADR-0006), JOIN reattach by clientInstanceId (now NOT_ALLOWED), global commandId shadowing (per-player key, game_core 5/5), release client accepting ws (requireSecureInvites), credential wipe on close (lifecycle_test). Remaining (kick-ban bypass via new clientInstanceId, pre-auth slot churn, LOW/NIT) recorded as Known Issues in docs/SECURITY.md (T17). check_all 10/10 ok |
| T16 | Review | UI review: screenshots on 3 sizes + independent reviewer | reviewer | MEDIUM | opus (inherited) | medium | DONE | 100% | T12 | PASS: independent reviewer viewed all 88 shots (22 states x 360x640/393x852/412x915/600x960): no tofu, no overflow, no Joker face leak; 1 MAJOR (result_360x640 ranking clipped) + MINORs (pause scrim inset, Korean mid-word breaks) fixed (compact winner hero <700dp, pause overlay above whole ScreenFrame, keepAll on 28 l10n Text widgets); re-rendered 88 shots; second independent re-review: all 3 RESOLVED, verdict PASS-WITH-ISSUES (remaining MINOR lobby_host_360x640 QR card hides player list until scroll; NITs). flutter analyze clean, app tests 31 + 22 shots pass, check_all 10/10 ok |
| T17 | Docs | Docs sync: all required docs with Implemented/Planned/Unverified + new-game guide | leader | MEDIUM | opus (inherited) | medium | DONE | 100% | T13,T14,T15,T16 | PASS: docs agent finished: 16 docs + ADR-0006 + README synced; leader spot-checked (ADR-0006 numbers match byte_capped_socket.dart:24-25, modules use `implements GameModule`, JOIN NOT_ALLOWED in MESSAGE_SPEC, LogMask only referenced in a comment in platform_core); T16 UI fixes did not change any documented behaviour |
| T19 | Stabilization | platform_core hardening: RECONNECT sessionId check, in-flight cmds on replaced conn, INPUT_LOCKED path, reconnect-token hashing | agent-platform | HIGH | opus (inherited) | high | DONE | 100% | T04 | PASS: platform_core 65/65 incl. reconnect_security_test (SESSION_MISMATCH, SHA-256 hashed tokens with constant-time compare + rotation, queued command on replaced connection not executed, INPUT_LOCKED then retry ok, kicked reason); apps/mobile kicked-reason test un-skipped and passing (31 passed) |
| T18 | Stabilization | Real-device matrix (Android/iOS phones, hotspot, 8 players) | user | HIGH | - | - | BLOCKED | 0% | T12 | - |
| T20 | Nearby | transport_nearby (pure Dart): NearbyPlatform contract, host/client transports, chunking, fake network; CompositeHostTransport (+localRoutes) + FallbackClientTransport | leader | HIGH | opus (inherited) | high | DONE | 100% | T03 | PASS: transport_nearby 13/13, transport_core 9/9 (route-prefixed peers, local routes excluded from endpoint, start fails when only local routes run); analyze clean |
| T21 | Nearby | QR `n` nearbyName + hasLan, platform_core credentials/host/client plumbing | leader | MEDIUM | opus (inherited) | medium | DONE | 100% | T20 | PASS: protocol 14/14 (nearby roundtrip, nearby-only omits h/p, name validation, legacy invite), platform_core 68/68 incl. nearby_room_test |
| T22 | Nearby | Android native bridge NearbyBridge.kt (play-services-nearby 19.5.1, P2P_STAR, runtime permissions) | android-nearby | HIGH | opus (inherited) | high | DONE | 100% | T20 | PASS: leader ran `flutter build apk --debug` and `--release` (R8) both OK; manifest has BLUETOOTH_*/NEARBY_WIFI_DEVICES/location(≤32) |
| T23 | Nearby | iOS native bridge NearbyBridge.swift (SPM NearbyConnections, .star, NSBonjourServices) | ios-nearby | HIGH | opus (inherited) | high | DONE | 100% | T20 | PASS: leader ran `flutter build ios --simulator --debug` OK; Runner.debug.dylib contains NearbyConnections symbols and both channel names |
| T24 | Nearby | App wiring: NearbyRoomNetwork (Nearby first, LAN fallback, in-process host loopback), MethodChannel adapter, release secure policy, ko/en/vi guidance | leader | HIGH | opus (inherited) | high | DONE | 100% | T21,T22,T23 | PASS: apps/mobile test/app/nearby_room_network_test.dart 4/4 (guest via nearby, fallback to lan, Nearby-only room w/o Wi-Fi, no route fails); flutter analyze clean; check_all 11/11 ok |
| T25 | Nearby | ADR-0007 + docs sync + independent review of Nearby code | docs-nearby, review-nearby | MEDIUM | opus (inherited) | medium | DONE | 100% | T24 | PASS: docs/adr/0007-nearby-transport.md present; NETWORK/OVERVIEW/SECURITY(14-16)/MESSAGE_SPEC/DEVICE_COMPATIBILITY/TEST_PLAN/NEARBY_CHANNEL synced; review findings fixed (per-message rate limit, 20 s pending-slot timeout, iOS endpointInfo cleanup, frame-limit doc) with 2 new tests -> transport_nearby 15/15; `tools/check_all.sh` exit 0 (11/11 ok); `flutter build ios --simulator --debug` built Runner.app. authToken auto-accept documented as accepted risk (SECURITY 15) |
| T26 | Nearby | Real-device Nearby matrix (Android↔Android, Android↔iOS, iOS↔iOS, BT off, permission denied, no-Wi-Fi host) | user | HIGH | - | - | BLOCKED | 0% | T24 | - |

## Active Work

- None. Remaining work (T18, T26) needs physical devices.

## Blockers

- T18: no physical Android/iOS devices available to the agent. Needs the user to run the device matrix (docs/testing/DEVICE_COMPATIBILITY.md). Simulator/emulator coverage is T12.
- T26: Nearby needs real radios (Bluetooth/Wi-Fi Direct); simulators cannot exercise it. Same device-matrix dependency as T18.

## Decisions

- Stay on local Flutter 3.27.1 / Dart 3.6 and pin compatible packages (ADR-0002).
- Host-authoritative star over LAN WebSocket; host player joins via loopback with hostSecret (ADR-0003).
- Release builds use wss with ephemeral self-signed cert pinned by SHA-256 fingerprint in QR (ADR-0004).
- Nearby Connections first with automatic LAN WebSocket fallback; host player uses an in-process loopback route (ADR-0007).
- After every committed change the host sends GAME_EVENTs then fresh public+private snapshots; snapshots are truth, events drive animation (STATE_SYNC.md).

## Latest Integration Result

- 2026-12-03: `tools/check_all.sh` exit 0, all 10 packages ok (protocol 11, transport_core 1, transport_websocket 28, game_core 5, platform_core 65, game_joker 39 incl. 10k sim, game_dummy 27, ui_kit 36, game_joker_ui 46, apps/mobile 31 passed + 22 screenshot-only skipped); tools/bot 6/6; tools/perf 10/10.
- Fix during integration: Joker/countdown simulations resent a duplicate commandId under a different player; after per-player idempotency that is (correctly) a new command. Simulations now resend from the original sender.
- Perf: tools/perf/results/2026-12-02-mac-loopback.json passed=true (loopback only).
- Screenshots: `PP_SHOTS=1 flutter test test/screens` -> 88 PNGs in /tmp/pp_shots (22 states x 4 sizes).
- 2026-12-03 (after T16): UI fixes in result_screen/game_screen/keepAll; `tools/check_all.sh` exit 0, all 10 ok; 88 screenshots re-rendered and independently re-reviewed.
- 2026-12-03 (Nearby): `tools/check_all.sh` exit 0, 11/11 ok (protocol 14, transport_core 9, transport_nearby 13, platform_core 68, apps/mobile 35 passed + 22 skipped); `flutter build apk --debug/--release` and `flutter build ios --simulator` OK.
- 2026-12-03 (T25 review fixes): `tools/check_all.sh` exit 0, 11/11 ok (transport_nearby 15); `flutter build ios --simulator --debug` OK.
