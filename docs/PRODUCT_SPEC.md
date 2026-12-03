# PartyPlay – Product Spec

> Working title "PartyPlay". The brand (name, tagline, colors, bundle ids) lives in one place:
> `apps/mobile/lib/app/brand.dart` (+ native app names). See "Renaming" in README.

## Vision
People in the same room each use their own phone to join one game. The physical table and the
digital table line up: turn order follows where people really sit, and cards "fly" between phones.

## Users & context
- 2–8 friends/family in one place, one Wi-Fi network or one phone's hotspot. No accounts, no internet.
- One participant creates a room (host). Others scan the QR on the host's screen.

## Core flows
1. Create room → QR shown (room id, host IPs, port, expiring join token, protocol version, max players, TLS fingerprint).
2. Scan QR → nickname/avatar → lobby (players, ready state, connection badges).
3. Seat registration: starting from the reference player and going **left**, everyone taps the big button
   in order. Host can undo/reorder/reset/confirm. Each player sees own seat number + left/right neighbours.
4. Host selects a game (registry, filtered by player count) → rules → ready → start.
5. Game (Joker first). Disconnect ⇒ pause with countdown; reconnect restores public + private state.
6. Result → play again / change game in the same room, same seats.

## Platform requirements
Android + iOS from one Flutter codebase, portrait, small screens to foldables, Korean default with
string resources for en/vi.

## Status
Live status is in `PROGRESS.md`. Summary by area, with pointers:

| Area | Implemented | Planned | Unverified |
|---|---|---|---|
| Lobby, seating, host-authoritative rooms | `docs/protocols/MESSAGE_SPEC.md`, `docs/architecture/OVERVIEW.md` | host-ended / room-ended UI states | on-device behaviour |
| LAN transport, Nearby transport, QR join, wss pinning | `docs/architecture/NETWORK.md`, ADR-0004, ADR-0006, ADR-0007 | Nearby authToken confirmation (ADR-0007) | Nearby discovery and Android↔iOS interop, Wi-Fi, hotspot, AP isolation, TLS on devices |
| Reconnect and pause/resume | `docs/protocols/STATE_SYNC.md` | sessionId always checked; kick hardening (`docs/SECURITY.md`) | heartbeat/grace tuning on devices |
| Joker rules and private views | `docs/architecture/GAME_PLATFORM.md`, `packages/game_joker` tests | Joker settings UI | card animations and feel on phones |
| Security controls | `docs/SECURITY.md` | items listed as Planned there | secure storage, permission prompts on devices |
| Device matrix | Simulator/emulator only (`docs/testing/DEVICE_COMPATIBILITY.md`) | — | all physical-device rows (T18 BLOCKED) |
