# Network Architecture

## Topology
Host-authoritative star over the local network. The host phone runs an `HttpServer` with a single
WebSocket path `/ws`; every participant (including the host's own UI over `127.0.0.1`) is one WebSocket.
No peer-to-peer mesh.

Two transports carry the same star (ADR-0007): Google Nearby Connections (`transport_nearby`, tried first)
and the LAN WebSocket (`transport_websocket`, fallback). The host runs both and an in-process loopback.

## Transport contract (`transport_core`)
- `HostTransport`: `startHost(HostConfig) → HostEndpoint`, `stopHost`, `sendToPeer`, `broadcast(except)`,
  `disconnectPeer`, `connectionEvents` (PeerConnected/PeerDisconnected + reason), `incomingMessages`, `dispose`.
- `ClientTransport`: `connect(ConnectTarget)`, `disconnect`, `send`, `incomingMessages`, `connectionState`, `dispose`.
- Peer ids are opaque and never reused; a reconnect always arrives as a new peer and is re-bound to the
  player by the room layer (reconnect token).
- `MemoryNetwork` implements both for deterministic tests (with link-drop simulation).

## LAN WebSocket (`transport_websocket`)
- Bind: `127.0.0.1` only when `HostConfig.bindLoopbackOnly` is set (host's own loopback client);
  otherwise `0.0.0.0` (anyIPv4) on the configured port (Implemented). Candidate addresses are
  chosen by `NetworkInterfaceSelector`:
  Wi-Fi/hotspot names first, private ranges preferred, VPN/cellular/link-local/CGNAT excluded, max 3 in QR.
  The client tries all candidates and keeps the first that connects.
- Limits (defaults in `transport_core`, Implemented):
  - `maxConnections` = 12, counting pending upgrades; over the limit the upgrade gets HTTP 503.
  - `maxFrameBytes` = 64 KiB; larger frames close with 1009.
  - `maxMessagesPerSecond` = 30 per peer; over the limit the peer is closed with 1008.
  - Byte budget below the WebSocket layer: capacity 2 × maxFrameBytes + 16 KiB, refill
    2 × maxFrameBytes per second; overdraw destroys the socket (ADR-0006). Tested in
    `packages/transport_websocket/test` ("huge frame is cut off at the socket byte budget, host stays up").
  - Binary frames close with 1003.
- Debug builds may use `ws://`; release builds require `wss://` (`requireSecureInvites` = `kReleaseMode`)
  with an ephemeral self-signed certificate whose SHA-256 fingerprint is in the QR and pinned by the
  client (ADR-0004). Pinning on real iOS/Android devices is Unverified.
- Release check (`room_controller.dart`): a plain `ws` invite is refused only when it has a LAN route
  (`hasLan && !secure`). A Nearby-only invite (no `h`/`p`) is accepted, because the Nearby link is encrypted.

## Nearby Connections (`transport_nearby`, ADR-0007)
- Pure Dart. `NearbyHostTransport` / `NearbyClientTransport` talk to the OS only through `NearbyPlatform`;
  the app implements it over the channels in `docs/architecture/NEARBY_CHANNEL.md`.
- Strategy P2P_STAR (Android) / `.star` (iOS), service id `app.partyplay.partyplay`.
- The host advertises a random rendezvous name `PP` + 10 alphanumerics (returned as `HostEndpoint.nearbyName`).
  The name goes into the QR as `n=`. The name is the endpoint info, and the client matches on it. It is not identity.
- Every incoming connection is accepted up to `maxConnections`; over the limit it is rejected. Authorization is
  the app-layer join/reconnect token, as on the WebSocket path.
- Messages are UTF-8 text split into BYTES payloads of at most 30 KiB (`[type:1][msgId:4][index:2][count:2]`
  header). The host enforces `HostConfig.maxFrameBytes` (default 64 KiB) on the reassembled message; the guest uses 1 MiB. The per-peer message rate limit is
  the same as on the WebSocket path. Oversize closes with `tooLarge`.
- Security: UKEY2 encryption from the platform, but the client and host **auto-accept** without comparing the
  `authToken`, so a handshake MITM is not excluded (ADR-0007, docs/SECURITY.md). Nearby-only rooms have no
  certificate fingerprint to pin.
- `ensurePermissions()` and `isAvailable()` are called by the transports at `startHost` and `connect`.
  Failures map to `permissionDenied` or `bindFailed` / `unreachable`.
- The client has no IP address, so `connectedHost` is always null and a resume starts Nearby again.

## Composite host and fallback client (`transport_core`)
- `CompositeHostTransport` runs several `HostTransport`s as one host. Peer ids are `<route>:<innerId>`.
  Routes in `localRoutes` (the in-process `lo` route) never contribute to the advertised endpoint. Start
  succeeds if at least one non-local route starts. Per-route failures are kept in `startErrors`.
- `FallbackClientTransport` tries `ClientRoute`s in order, filtered by `canHandle`. It stays on the first that
  connects. A route's `timeout` overrides the target timeout (Nearby uses 12 s in the app).
- App wiring (`apps/mobile/lib/app/room/room_network.dart`, `NearbyRoomNetwork`):
  - Host: `nb` (Nearby) + `ws` (LAN, same secure policy as `LanRoomNetwork`) + `lo` (loopback, local only).
  - Guest: `loopback` (only when the invite host is `loopback`) → `nearby` (when `n` is present) → `lan`.
  - A Nearby-only invite carries `n` and no `h`/`p`. The host's own player still joins through `lo`, so a host
    with no Wi-Fi address can open a room.

## Ordering & consistency
- WebSocket (TCP) preserves order **within one connection**. The host additionally stamps a per-recipient
  `sequence` and a room `stateVersion`.
- Across reconnects ordering is not guaranteed → no event replay; the host sends fresh public + private
  snapshots (see `docs/protocols/STATE_SYNC.md`).
- All mutations go through one serialized command queue on the host.

## Liveness
Heartbeat 3 s (client PING → host PONG), timeout 10 s, reconnect grace 60 s (initial values; to be tuned on
real devices — **Unverified**). The values are `RoomTimings` defaults in `platform_core`
(handshake timeout 10 s, join token TTL 30 min, reconnect backoff 1 s to 8 s).

## Platform notes
- iOS: `NSLocalNetworkUsageDescription` (Local Network prompt on first LAN access), `NSCameraUsageDescription`
  for QR, `NSBluetoothAlwaysUsageDescription` for Nearby, and `NSBonjourServices` = `_CDE85192E1AB._tcp`
  (Nearby's service type, SHA-256 of the service id). Nearby's iOS library is linked as a Swift package
  (`google/nearby`). Prompt behaviour on devices is Unverified.
- iOS ATS: ws:// to LAN IPs requires `NSAllowsLocalNetworking` (debug); wss with a pinned self-signed cert is
  validated in `badCertificateCallback` is Unverified on device.
- Android: main manifest declares `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CAMERA`, and for
  Nearby the Bluetooth permissions (`BLUETOOTH*` up to API 30, `BLUETOOTH_SCAN`/`ADVERTISE`/`CONNECT`),
  `NEARBY_WIFI_DEVICES`, and location (`ACCESS_FINE_LOCATION` ≤ API 32, `ACCESS_COARSE_LOCATION` ≤ API 30).
  Nearby needs Google Play services (`play-services-nearby` 19.5.1).
  Cleartext is allowed only in the debug `network_security_config`. `minSdk` is 24;
  `targetSdk` comes from `flutter.targetSdkVersion` (not pinned in the repo). The Android local-network
  permission rules depend on targetSdk; see https://developer.android.com/privacy-and-security/local-network-permission.
  Whether these apply on a real device is Unverified.
- AP client isolation (guest Wi-Fi) blocks phone-to-phone traffic: the join screen shows a diagnostic
  checklist (same Wi-Fi? guest network? try hotspot from host phone).

## Future transports
A new transport implements `HostTransport` / `ClientTransport` and joins the composite and fallback
classes. The room layer does not change. Multipeer (iOS only) and WebRTC are not planned (ADR-0007).

## Status
- **Implemented (code and package tests):** the transport contract, LAN ws/wss, limits, byte budget,
  pinning, `transport_nearby` (chunking, host/client, 15 tests), `CompositeHostTransport` and
  `FallbackClientTransport`, Nearby-first app wiring with loopback, nearby-only invites, and the
  Android/iOS native bridges. Android and iOS builds compile (debug/release APK, iOS simulator).
- **Unverified:** all platform notes above, NetworkInterfaceSelector on real Wi-Fi/hotspot, AP
  isolation handling, Nearby discovery and connection on real phones (Bluetooth off, permission denied,
  Android↔iOS interop). Real-device testing (T18) has not run.

Evidence is tracked in `PROGRESS.md`; device status in `docs/testing/DEVICE_COMPATIBILITY.md`.
