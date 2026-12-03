# ADR-0007: Nearby Connections transport with LAN WebSocket fallback

- Status: Accepted (2026-12-03). Implemented in code; real-device behaviour and Android↔iOS interop are Unverified.

## Context
PartyPlay rooms were reachable only over the LAN WebSocket (ADR-0003, ADR-0004). That needs a shared
Wi-Fi or hotspot with no AP isolation, which fails on guest networks, on phones without a Wi-Fi
address, and in rooms where nobody has a router. The MVP goal is an offline room that works when
phones are merely near each other. Google Nearby Connections (P2P_STAR / `.star`) provides
discovery and encrypted links over Bluetooth, BLE and Wi-Fi without a shared network. Its Android
library is `play-services-nearby`; on iOS it ships as the `NearbyConnections` Swift package.

Constraints that shaped the decision:
- Dart is pinned to 3.6 (ADR-0002). Third-party Flutter plugins that need Dart ≥3.10 are not usable.
- Pure Dart packages must not import Flutter, and `platform_core` must not know about any transport
  (AGENTS.md). The room layer must not change for a new transport.
- The host's own player goes through the same command pipeline as remote players (ADR-0003).

## Decision
1. **New package `packages/transport_nearby` (pure Dart).** It implements `HostTransport` and
   `ClientTransport` over a `NearbyPlatform` interface. The OS side is injected. Payloads are chunked
   below the 30 KiB BYTES limit with a small header and reassembled per endpoint. `fake_nearby.dart`
   (exported from `testing.dart`) is the in-memory test double.
2. **Native bridges live in the app.** `NearbyBridge.kt` (Android) and `NearbyBridge.swift` (iOS) implement the
   `app.partyplay/nearby` method and event channels (docs/architecture/NEARBY_CHANNEL.md). The iOS
   library is only available as a Swift package. The app uses plain `MethodChannel`/`EventChannel`, not Pigeon
   (the earlier ROADMAP idea).
3. **Nearby first, LAN WebSocket as automatic fallback.** `NearbyRoomNetwork` (apps/mobile) wires:
   - Host: `CompositeHostTransport` with routes `nb` (Nearby advertising), `ws` (LAN WebSocket, same
     policy as before) and `lo` (in-process loopback, local only, never advertised).
   - Guest: `FallbackClientTransport` with routes loopback → nearby (12 s timeout) → lan.
     Each connect starts again from the first route.
4. **QR carries the Nearby name.** `RoomInvite` gets an optional `n` query parameter (the
   rendezvous name, `[A-Za-z0-9]{6,32}`). `h` and `p` are omitted for a Nearby-only room.
   Parsers that predate `n` ignore it.
5. **Host can play without Wi-Fi.** The `lo` route lets the host's own player join even when the
   LAN route cannot start. The room opens if at least one non-local route (`nb` or `ws`) starts.
6. **Release policy.** The plain-`ws` refusal applies only when the invite has a LAN route
   (`hasLan && !secure`). A Nearby-only invite is accepted in release builds because Nearby links are
   encrypted by the platform (UKEY2).

### Security decision (accepted trade-off)
- Nearby connections use UKEY2 encryption. PartyPlay **auto-accepts** every connection and does **not**
  compare the `authToken` (verification code) shown on both ends. An active man-in-the-middle during
  the handshake is therefore not excluded at the transport layer.
- Authorization stays at the application layer: the QR `joinToken` for a new join, and per-player
  reconnect tokens (stored as hashes on the host) for resume. A MITM that does not hold the join
  token cannot take a seat, but one that observes the QR, or sits in the handshake of a legitimate
  join, may still learn tokens. This is accepted for the MVP and tracked in docs/SECURITY.md.
- `authToken` and payload bytes are never logged. The native bridges contain no logging calls.

## Alternatives considered
- **Navideck/nearby Flutter plugin.** Rejected: requires Dart ≥3.10, while the repo pins Dart 3.6
  (ADR-0002). Upgrading the toolchain for one transport was not justified.
- **WebRTC data channels.** Rejected for the MVP: it needs a signalling path and ICE/STUN handling
  for a purely local room, which adds moving parts and a new dependency surface. It is not offline
  without extra work.
- **Wi-Fi/LAN only (status quo).** Kept as the fallback. Alone it fails without a shared network,
  on AP-isolated guest Wi-Fi and on phones without a Wi-Fi address.
- **MultipeerConnectivity on iOS plus a separate Android transport.** Rejected: two protocols that
  cannot talk to each other would not give Android↔iOS rooms, which is the product requirement.
- **Raw Bluetooth (RFCOMM/BLE) implemented by the app.** Rejected: much more platform code and
  reliability work than using the Nearby library.

## Consequences
- The room layer, `platform_core` and the game packages do not change. Only the transport choice in
  the app and the QR format changed.
- Adds `play-services-nearby` 19.5.1 on Android (with `-Xskip-metadata-version-check`, because its
  Kotlin metadata is newer than the pinned toolchain) and the `NearbyConnections` Swift package on iOS.
  Adds Bluetooth, location (Android ≤12L) and Nearby Wi-Fi permissions, and the iOS Bluetooth and Bonjour
  usage keys.
- Auto-accept with no authToken comparison is a known gap (see Security decision). Closing it (a UI
  confirmation step or a verified comparison) is Planned; it is not in the code.
- Nearby-only invites skip the release `wss` requirement because there is no certificate fingerprint
  to pin. Their protection is the platform's encryption plus the app-layer tokens.
- Verified: `packages/transport_nearby` tests (13, all pass), `flutter build apk --debug` and `--release`,
  `flutter build ios --simulator`, and the NearbyConnections symbols are linked. App-level room tests
  (4 in `apps/mobile/test/app/nearby_room_network_test.dart`) exist; their latest run is recorded in PROGRESS.md.
- Unverified: all real-device behaviour (discovery, connection latency, throughput, Bluetooth off,
  permission denial, background behaviour) and Android↔iOS interop. Interop problems are reported
  upstream in google/nearby issue #1720; this ADR did not re-check that thread. Device tests are T18,
  which is BLOCKED (no physical devices).
