# Architecture Overview

```
                    ┌──────────────────────── apps/mobile (Flutter) ─────────────────────────┐
                    │ screens (go_router) · Riverpod providers (composition root) · l10n      │
                    │ brand.dart · lifecycle/wakelock · permissions · secure storage           │
                    └───────┬──────────────┬───────────────┬──────────────┬────────────────────┘
                            │              │               │              │
                    platform_core     transport_websocket  game_joker(_ui) ui_kit
                    (RoomHost,        (LAN ws/wss,         game_dummy      (tokens, components,
                     RoomClient,       NIC selection,                       SFX/haptics)
                     SeatManager)      TLS pinning)
                       │   │   │           │
                 protocol  │  game_core ◄──┘(games depend only on game_core)
                           transport_core (interfaces + in-memory test transport)
```

## Layers
| Layer | Package | Knows about |
|---|---|---|
| Wire format | `protocol` | nothing (JSON, freezed models) |
| Transport contract | `transport_core` | strings + peer ids |
| Transport impl | `transport_websocket` | dart:io sockets, TLS |
| Transport impl | `transport_nearby` | Nearby Connections contract only (pure Dart; OS via `NearbyPlatform`) |
| Game contract | `game_core` | nothing about network |
| Games | `game_joker`, `game_dummy` | `game_core` |
| Room/platform | `platform_core` | protocol + transport_core + game_core (never a concrete game or socket) |
| UI kit | `ui_kit`, `game_joker_ui` | Flutter |
| App | `apps/mobile` | everything; wires concrete implementations |

## Runtime picture
- Host phone: `RoomHost` (+ `CompositeHostTransport`: Nearby `nb`, LAN `ws`, in-process loopback `lo`)
  **and** a `RoomClient` over loopback for its own UI.
- Other phones: `RoomClient` (+ `FallbackClientTransport`: Nearby, then LAN WebSocket).
- Without the app wiring (tests, desktop dev runs) the host uses the LAN WebSocket transport alone.
- Truth lives only in `RoomHost` → `GameSession` → `GameEngine` state.

## Key decisions
- ADR-0001 modular monorepo (Accepted).
- ADR-0002 toolchain and dependency pinning, Flutter 3.27.1 / Dart 3.6 (Accepted).
- ADR-0003 host-authoritative room with loopback host client (Accepted; the host-ended UI is Planned).
- ADR-0004 wss with ephemeral certificate and fingerprint pinning (Accepted; device TLS Unverified).
- ADR-0005 room layer is host-authoritative (Accepted; reconnect hashing implemented; room-ended UI Planned).
- ADR-0006 byte budget below the WebSocket layer (Accepted).
- ADR-0007 Nearby Connections transport with LAN WebSocket fallback (Accepted; device behaviour Unverified).

## Status
- **Implemented (with package tests):** `protocol`, `transport_core`, `transport_websocket`, `game_core`,
  `platform_core` (RoomHost/RoomClient, seating, heartbeat, reconnect), `game_joker`, `game_dummy`,
  and the app wiring that uses them.
- **Implemented (code and package tests, not device-tested):** `transport_nearby`, composite host and
  fallback client in `transport_core`, Android and iOS Nearby bridges (`docs/architecture/NEARBY_CHANNEL.md`).
- **Implemented, UI partly done:** app screens for lobby, seating, and game table; the game UI plug-in
  point is in `apps/mobile/lib/features/game/game_screen.dart`.
- **Planned:** Nearby authToken confirmation (auto-accept gap, ADR-0007); host-ended and room-ended UI states; Joker settings UI (not verified in code).
- **Unverified:** everything that depends on real phones, networks, OS permissions, or performance on
  devices (see `docs/testing/DEVICE_COMPATIBILITY.md`). Real-device testing (T18) is BLOCKED.
- Task status is tracked in `PROGRESS.md`.
