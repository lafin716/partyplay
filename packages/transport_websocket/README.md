# transport_websocket

LAN WebSocket implementation of the `transport_core` contracts (`HostTransport`, `ClientTransport`).
Pure Dart: no Flutter imports.

## Public API (`lib/transport_websocket.dart`)
- `LanWebSocketHostTransport`: HTTP server exposing `/ws`. `ws://` by default; `wss://` with an
  ephemeral pinned certificate when `HostConfig.secure` is set.
- `LanWebSocketClientTransport`: one connection to one host. Races `ConnectTarget.hosts` in parallel,
  first successful upgrade wins.
- `NetworkInterfaceSelector`: ranks local IPv4 addresses for the invite (RFC 1918 only) and
  diagnoses why none are usable (`LanAddressStatus`).
- `TlsIdentity`: per-start EC P-256 self-signed certificate and its SHA-256 fingerprint.

## Behaviour
- Peer ids: 128-bit random hex, unique per host instance.
- Frame size counts UTF-8 bytes; oversize closes the peer with 1009 (`tooLarge`).
- Token bucket per peer: burst = `maxMessagesPerSecond`, continuous refill; exceeding closes with 1008
  (`rateLimited`). The app must pace bulk sends.
- Binary frames close the peer with 1003.
- Connections above `maxConnections` get HTTP 503 at upgrade time. No `PeerConnected` is emitted, so
  the client sees `refused`.
- Non-`/ws` paths get 404; non-upgrade requests on `/ws` get 400.
- Server-side WebSocket ping every 5 s detects dead sockets.
- `startHost` with no usable LAN IPv4 throws `unreachable` with the reason in `detail`.
- `wss`: clients accept only a certificate whose DER SHA-256 equals `certFingerprint` (constant-time
  compare). Mismatch throws `certificateMismatch`. See `docs/adr/0004-wss-certificate-pinning.md`.

## Dependencies (resolved with Dart 3.6.0 / Flutter 3.27.1, `pubspec.lock`)
| Package | Version | License | Use |
|---|---|---|---|
| basic_utils | 5.8.2 | MIT (checked in pub cache) | EC key, CSR, self-signed certificate |
| crypto | 3.0.8 | BSD-3-Clause (checked in pub cache) | SHA-256 fingerprint |
| pointycastle | 4.0.0 | Bouncy Castle-style MIT license (transitive via basic_utils; file not yet re-checked) | transitive |
| transport_core | 1.0.0 (path) | repo | contracts |

Dev: `test` 1.26.3, `lints` 5.1.1.

## Toolchain evidence
- `dart --version`: Dart SDK 3.6.0 (stable), macos_arm64.
- `pubspec.yaml` `environment.sdk: ^3.6.0`. `dart pub get` resolves without SDK bump.

## Verification
- `dart analyze`: No issues found.
- `dart test`: 26 passed (run three times, all green).

## Unverified
- Android and iOS: NIC names (`wlan0`, `en0`, `ap0`, `swlan0`) and whether `NetworkInterface.list`
  reports the hotspot address.
- iOS App Transport Security and Android cleartext policy for `ws://`. These are app-level manifest
  and Info.plist settings.
- SEC1 EC PEM loading in `SecurityContext` on iOS (SecureTransport) and Android (BoringSSL). Only
  macOS was exercised.
- Closing an `HttpClient` used for a connect attempt: confirmed that the winning socket survives
  `client.close(force: true)` on macOS only.
