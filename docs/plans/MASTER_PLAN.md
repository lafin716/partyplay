# PartyPlay — Master Plan

Goal (definition of done for the MVP): real users on Android and iOS join one room by QR code and play
Joker (Old Maid) from start to finish, in their real seating order, reliably, with no server/internet.

## Assumptions
- Toolchain: local Flutter 3.27.1 / Dart 3.6.0 (not upgraded; ADR-0002). Packages pinned to compatible versions.
- Test environment available to agents: macOS, iOS Simulator (iPhone 15 / SE), Android emulator (Pixel_2_API_36).
  **No physical devices** are available to the agent ⇒ the real-device matrix is recorded as *Unverified*.
- Monorepo with path dependencies (no melos). `tools/check_all.sh` runs everything.
- Dev builds may use plaintext `ws://`; release builds use `wss://` with an ephemeral self-signed cert pinned by
  SHA-256 fingerprint carried in the QR (ADR-0004).

## Phases and exit criteria
| Phase | Scope | Exit criteria (observable) | Status (2026-12-03) |
|---|---|---|---|
| 0 POC | Contracts, WebSocket host on device, loopback + emulator connection, QR | ws/wss loopback tests pass; app hosts on simulator and a second instance (emulator/bot) joins | Implemented (loopback/simulator); real-device Unverified (T18) |
| 1 Platform core | RoomHost/RoomClient, lobby, seats, registry, heartbeat, reconnect | platform_core tests on MemoryNetwork + real WebSocket pass | Implemented |
| 2 Joker engine | Pure rules, invariants, 10k simulations | `dart test` in game_joker incl. 10,000 simulated games 2–8p | Implemented |
| 3 Multiplayer | Engine ↔ protocol ↔ app, bots | Full game host + N bot clients over real sockets ends with consistent state | Implemented (loopback sockets + bots) |
| 4 UI/UX | Design system, 16 screens, animations, SFX, haptics, l10n | Screenshots on 3 sizes reviewed; widget tests | Implemented; screenshots on 4 sizes independently reviewed (T16); device FPS/audio/haptics Unverified |
| 4b Nearby transport (ADR-0007) | `transport_nearby` + composite host / fallback client, Android and iOS bridges, `n` invite param | Package tests pass (15), app tests (4), debug/release APK and iOS simulator build succeed | Implemented (code); device discovery and Android↔iOS interop Unverified (T18 BLOCKED) |
| 5 Stabilization | Network fault tests, security, perf tooling | Fault/security tests pass; perf measured numbers recorded | Implemented except real-device matrix (T18 BLOCKED); perf numbers loopback only |
| 6 Extension | Dummy game + developer guide | Dummy game registered and playable via bots; guide written | Implemented |

## Contracts (leader-owned)
`packages/protocol`, `packages/transport_core`, `packages/game_core` — implemented and tested first.
Changing them requires leader approval and doc updates (MESSAGE_SPEC, GAME_PLATFORM).

## Work breakdown
See `PROGRESS.md` (task graph, owners, complexity, model, validation).

## Out of scope (MVP)
Backend, accounts, matchmaking, internet play, rankings, friends, chat/voice, IAP, ads, game downloads,
host migration, mid-game joins, sensor-based seating.
