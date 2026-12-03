# AGENTS.md — PartyPlay

Guidance for humans and AI agents working in this repository.

## What this is
PartyPlay: offline LAN party-game platform (Flutter, Android + iOS). One phone hosts a
WebSocket server; others join by QR. Host-authoritative star topology. First game: Joker (Old Maid).

## Layout
| Path | Kind | Responsibility |
|---|---|---|
| `apps/mobile` | Flutter app | Composition root, screens, routing, l10n, platform glue |
| `packages/protocol` | Dart | Envelope, message types, error codes, payload models (freezed), QR invite, log masking |
| `packages/transport_core` | Dart | `HostTransport` / `ClientTransport` interfaces + in-memory transport for tests |
| `packages/transport_websocket` | Dart | LAN WebSocket (ws/wss) implementation, interface selection, TLS pinning |
| `packages/transport_nearby` | Dart | Nearby Connections transport: `NearbyPlatform` contract, host/client, 30 KiB chunking, fake platform for tests |
| `packages/game_core` | Dart | `GameDefinition`, `GameEngine`, `GameSession`, `GameRegistry`, `RandomSource` |
| `packages/platform_core` | Dart | `RoomHost`, `RoomClient`, seat manager, heartbeat, reconnect |
| `packages/game_joker` | Dart | Joker rules engine (pure, deterministic) + simulation |
| `packages/game_dummy` | Dart | Minimal test game proving module extensibility |
| `packages/ui_kit` | Flutter | Design tokens, components, SFX/haptics service |
| `packages/game_joker_ui` | Flutter | Joker table widgets and card animations |
| `docs/` | Markdown | Specs, architecture, protocol, rules, testing, ADRs, guides |
| `tools/` | Scripts | Bot CLI, perf measurement, asset generation |

## Rules
- Pure Dart packages must NOT import Flutter. Game rules never import platform_core/transport.
- platform_core never references a concrete game; it only uses `game_core` + `GameRegistry`.
- No global singletons; inject dependencies (Riverpod providers in the app).
- The host's own UI goes through the same command pipeline as remote clients (loopback join).
- Never trust client-supplied `playerId`; identity = authenticated connection.
- Secrets (tokens, card faces) never go to logs unmasked (`LogMask`). Never broadcast private state.
- Changing a game rule ⇒ update `docs/game-rules/*` and tests in the same change.
- Architectural decisions ⇒ add an ADR in `docs/adr/`.
- Toolchain pinned to local Flutter 3.27.1 / Dart 3.6 (see ADR-0002). Don't bump SDK constraints casually.
- Images are generated only with the Codex CLI (`codex-image` skill). No Google image APIs.
- Do not use `rm -rf`; move to `/tmp/pp_trash_*` instead.

## Commands
```bash
tools/check_all.sh            # pub get + analyze + test for every package
cd packages/<pkg> && dart test
cd apps/mobile && flutter test && flutter run
dart run tools/bot/bin/bot.dart --help   # headless bot players (see tools/README.md)
```

## Status tracking
`PROGRESS.md` is the single source of truth for task status. Plans: `docs/plans/MASTER_PLAN.md`.
Every doc separates **Implemented / Planned / Unverified**.
