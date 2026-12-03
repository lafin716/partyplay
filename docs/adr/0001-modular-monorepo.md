# ADR-0001: Modular monorepo with pure-Dart core packages

- Status: Accepted (2026-12-02); still in force as of 2026-12-03. Package list in `docs/architecture/OVERVIEW.md`.

## Context
PartyPlay must keep adding games and transports (WebSocket now, Nearby/WebRTC later)
without rewriting the platform, and game rules must be testable without a device.

## Decision
- One repository, Flutter app in `apps/mobile`, packages under `packages/`.
- Path dependencies only (no melos) – fewer moving parts; `tools/check_all.sh` runs every package.
- Pure Dart (no Flutter) packages: `protocol`, `transport_core`, `transport_websocket`,
  `game_core`, `platform_core`, `game_joker`, `game_dummy`.
- Flutter packages: `ui_kit`, `game_joker_ui`.
- Dependency direction: app → (platform_core, transports, games, ui) ; platform_core → (protocol,
  transport_core, game_core) ; games → game_core only.
- DI via constructor injection; Riverpod providers in the app are the composition root.

## Consequences
- Games/transport are swappable; rules run in `dart test` (10k simulations in seconds).
- Each package has its own pubspec; version drift is controlled by ADR-0002.
