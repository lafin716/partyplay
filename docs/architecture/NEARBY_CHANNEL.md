# Nearby Connections platform channel contract

Status: **Implemented** (Dart side + Android Kotlin + iOS Swift bridges). Real-device
behaviour and Android↔iOS interop are **Unverified** (no physical devices; see T18/T26).

The Dart `transport_nearby` package is pure Dart and talks to the OS only through the
`NearbyPlatform` interface. The app (`apps/mobile`) provides `MethodChannelNearbyPlatform`,
which maps the interface onto the channels below. Both native bridges live in the app
(`android/app/src/main/kotlin/.../NearbyBridge.kt`, `ios/Runner/NearbyBridge.swift`) because
the iOS library (`NearbyConnections`) ships only as a Swift Package.

## Constants

| Name | Value |
|---|---|
| Method channel | `app.partyplay/nearby` |
| Event channel | `app.partyplay/nearby/events` |
| Service ID | `app.partyplay.partyplay` |
| Strategy | Android `Strategy.P2P_STAR`, iOS `.star` |
| iOS Bonjour type (`NSBonjourServices`) | `_CDE85192E1AB._tcp` (SHA-256(serviceId)[0..6] upper hex) |

Endpoint info / context is the **UTF-8 bytes of a string** on both platforms
(Android `startAdvertising(byte[] endpointInfo, ...)` / `DiscoveredEndpointInfo.getEndpointInfo()`;
iOS `startAdvertising(using: Data)` / `didFind endpointID, with context: Data`).

## Methods (Dart → native)

All arguments are a `Map<String, Object?>`. Every method returns `null` on success or throws a
`PlatformException` with one of the codes below.

| Method | Args | Notes |
|---|---|---|
| `ensurePermissions` | – | Requests runtime permissions. Returns `bool` (all granted). Android: BLUETOOTH_SCAN/ADVERTISE/CONNECT (31+), NEARBY_WIFI_DEVICES (33+), ACCESS_FINE_LOCATION (≤32). iOS: returns `true` (system prompts on first use). |
| `isAvailable` | – | Returns `bool`. Android: Google Play services available. iOS: `true`. |
| `startAdvertising` | `endpointInfo: String` | Host. Starts advertising `serviceId` with P2P_STAR/.star. |
| `stopAdvertising` | – | |
| `startDiscovery` | – | Client. |
| `stopDiscovery` | – | |
| `requestConnection` | `endpointId: String, endpointInfo: String` | Client → host. |
| `acceptConnection` | `endpointId: String` | Called after `connectionInitiated`. Android: `acceptConnection(id, payloadCallback)`. iOS: invokes the stored `verificationHandler(true)`. |
| `rejectConnection` | `endpointId: String` | Android `rejectConnection`; iOS `verificationHandler(false)`. |
| `sendBytes` | `endpointId: String, bytes: Uint8List` | One BYTES payload (≤ 30 KiB; Dart chunks larger frames). |
| `disconnect` | `endpointId: String` | |
| `stopAll` | – | Stops advertising, discovery and all endpoints. |

Error codes: `UNAVAILABLE` (no Play services / library), `PERMISSION_DENIED`,
`ALREADY_ADVERTISING`, `ALREADY_DISCOVERING`, `NOT_CONNECTED`, `FAILED` (message = native
status/description).

## Events (native → Dart)

Each event is a `Map` with `type` plus fields. Delivered on the platform main thread.

| type | Fields | Android source | iOS source |
|---|---|---|---|
| `endpointFound` | `endpointId`, `endpointInfo` (String) | `onEndpointFound` (service id must match) | `discoverer(_:didFind:with:)` |
| `endpointLost` | `endpointId` | `onEndpointLost` | `discoverer(_:didLose:)` |
| `connectionInitiated` | `endpointId`, `endpointInfo`, `authToken`, `incoming` (bool) | `onConnectionInitiated` (`info.endpointInfo`, `info.authenticationDigits`, `info.isIncomingConnection`) | `connectionManager(_:didReceive verificationCode:from:verificationHandler:)` (store handler; `incoming` = true when advertising side) |
| `connectionResult` | `endpointId`, `success` (bool), `status` (String) | `onConnectionResult` | `didChangeTo .connected` → success; `.rejected` → failure |
| `disconnected` | `endpointId` | `onDisconnected` | `didChangeTo .disconnected` |
| `payload` | `endpointId`, `bytes` (Uint8List) | `PayloadCallback.onPayloadReceived` (BYTES only; others ignored) | `didReceive data:withID:from:` |

iOS advertiser connection requests (`didReceiveConnectionRequestFrom`) are auto-accepted
natively; the authorization decision is made by Dart at `connectionInitiated`
(accept/reject), which gates the stored verification handler.

## Security notes

- Nearby encrypts every connection with UKEY2. PartyPlay does **not** compare the
  `authToken` out of band (it auto-accepts), so an active MITM during the handshake is not
  excluded. The app-layer `joinToken` and per-player reconnect tokens still authorize the
  player. See ADR-0007 and docs/SECURITY.md.
- `authToken` and payload bytes must never be logged unmasked.

## Dart-side behaviour notes

- Both transports call `isAvailable` and `ensurePermissions` before advertising (host start)
  or discovering (client connect). Failures map to `bindFailed` / `permissionDenied`, and the
  app falls back to the LAN WebSocket route (`CompositeHostTransport` / `FallbackClientTransport`).
- The host device's own player joins through an in-process `lo` route (memory transport),
  never through Nearby or the LAN socket. `lo` is a local route: it never contributes to the
  invite.
- Host rate limit (`HostConfig.maxMessagesPerSecond`) is charged **once per message** (on its
  first chunk). Chunks per message are bounded by `HostConfig.maxFrameBytes` (64 KiB default)
  in the assembler. The client's own reassembly limit is 1 MiB.
- An accepted connection that never reports `connectionResult` is disconnected after
  `pendingTimeout` (20 s), so it cannot hold a connection slot forever.
- iOS drops a lost endpoint's cached `endpointInfo` unless it is pending or connected.
