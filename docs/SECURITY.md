# Security

## Threat model
Anyone on the same LAN may connect to the host port, sniff traffic (on open Wi-Fi) or send crafted
messages. Players may try to see other hands or act out of turn. The host phone is trusted to run
the game honestly (see Known limitations).

## Controls
| Control | Status | Where |
|---|---|---|
| Join token ≥128-bit, expires (30 min default), rotatable, cleared on room close | Implemented | `platform_core` RoomHost, `RoomTimings` |
| Per-player reconnect token ≥128-bit, stored as SHA-256 hash, compared in constant time, rotated on every reconnect | Implemented | RoomHost (`_hashToken`, `_constantTimeEquals`) |
| Host player authenticated by per-room `hostSecret` (loopback) | Implemented | RoomHost |
| Identity = connection; client `playerId` ignored | Implemented | RoomHost |
| JOIN rejects a `clientInstanceId` that is already in the room (NOT_ALLOWED); reconnect is the only re-attach path | Implemented | RoomHost `_handleJoin` |
| RECONNECT checks playerId, reconnectToken hash, clientInstanceId, kicked, expiry; `sessionId` only when the client sends one | Implemented (sessionId partial) | RoomHost `_handleReconnect` |
| Schema validation, max message size, unknown type, version check | Implemented | `protocol` codec + RoomHost |
| Byte budget per connection below WebSocket framing (ADR-0006) | Implemented | transport_websocket |
| Rate limits: 30 messages/s per peer (transport close 1008; app ERROR `RATE_LIMITED`) and app-level commands | Implemented | transport_websocket + RoomHost |
| Max concurrent connections, 12, including pending upgrades (HTTP 503) | Implemented | transport_websocket |
| Handshake timeout 10 s drops pending peers | Implemented | RoomHost `tick()` |
| Command idempotency keyed by `playerId` + `commandId` (512 remembered) | Implemented | RoomHost, GameSession |
| Private state sent only to its owner; opaque per-turn card handles | Implemented | game_joker + RoomHost |
| Log masking of tokens and card faces (`LogMask`) | Partial: used only by the bot CLI (`tools/bot`) and tests | protocol |
| Release: wss with ephemeral cert, SHA-256 fingerprint pinned via QR; `requireSecureInvites` = release mode | Implemented in code (ADR-0004); device behaviour Unverified | transport_websocket, apps/mobile |
| Reconnect credentials stored in secure storage (`flutter_secure_storage`) | Implemented in code; device behaviour Unverified | apps/mobile `SecureCredentialStore` |
| Credentials cleared on room close (join/host secrets nulled, reconnect hashes emptied) | Implemented | RoomHost `closeRoom()` |
| No home-made crypto (Dart TLS + standard X.509 + SHA-256) | Implemented | — |
| Nearby Connections links encrypted by the platform (UKEY2) | Implemented in code; device behaviour Unverified | transport_nearby, NearbyBridge |
| Nearby `authToken` / payload bytes never logged; native bridges have no logging calls | Implemented (code review) | transport_nearby, NearbyBridge.kt/.swift |
| Nearby-only invites do not require wss (no cert to pin); app-layer joinToken and reconnect tokens still required | Implemented; by design (ADR-0007) | apps/mobile `room_controller.dart` |

## Known limitations and issues
These are open. Each is either Planned or accepted; none is fixed by a test that proves it closed.

1. **Kick ban can be bypassed.** A kicked player is recorded by `clientInstanceId`. A client that
   generates a new `clientInstanceId` and holds a still-valid join token can re-join. Planned fix:
   rotate the join token on kick and refresh the lobby QR.
2. **Pre-auth slot churn.** Unauthenticated sockets occupy slots up to `maxConnections` (12) until
   the 10 s handshake timeout. Bounded, but a LAN peer can hold slots briefly. No dedicated mitigation is
   implemented yet.
3. **ERROR amplification.** Over-limit and undecodable messages get an ERROR reply. A peer can
   make the host send replies at up to the rate limit. Not yet capped separately.
4. **`sessionId` is checked only when the client provides it.** A RECONNECT without `sessionId`
   is accepted if the other checks pass.
5. **Invite field length caps are missing.** `RoomInvite.parse` has no per-field caps for `r`,
   `h`, `t`. `m` is parsed with `int.tryParse` (default 8).
6. **LogMask keeps 4 characters** of a token (`token()` returns the first 4 chars then `***`, or
   `***` for values under 8 chars). This is a deliberate debugging aid, but it is not zero
   disclosure.
7. **`avatarId` is only checked for emptiness.** Its charset and length are not restricted by the
   host.
8. **ROOM_CLOSED carries a sequence number.** `closeRoom()` sends it through `_sendSeq`, which sets
   `sequence` and `stateVersion`. This differs from the spec rule that only events and snapshots
   are sequenced. The message is best-effort: clients may not receive it.
9. **`integration_test` prints the invite.** `apps/mobile/integration_test/lan_play_test.dart`
   prints `PP_INVITE_OUT`. The invite contains the join token and certificate fingerprint. Only
   test runs print it, but do not capture those logs as artefacts.
10. **`JokerState.toJson` includes all hands.** It is marked "Debug only: contains secrets". It is
    not on any broadcast path. Do not add it to a broadcast or log.
11. **Stale card handles are rejected, not raced.** The host serialises commands, so a
    `SHUFFLE_HAND` or draw with an old handle gets INVALID_COMMAND `unknown handle`. The result
    is a rejection, not a data race.
12. **A malicious host can cheat.** It holds the full deck and RNG. This is inherent to the
    host-authoritative trust model without a third party.
13. **Anyone with the QR code can join** while the join token is valid. Rotating or closing the
    room is the only remedy today.
14. **Debug builds allow plain `ws://`.** `requireSecureInvites` is `kReleaseMode`, so release
    builds require wss for any invite with a LAN route. Nearby-only invites are accepted in release
    builds (ADR-0007).
15. **Nearby handshake is auto-accepted without an authToken check (MITM not excluded).** Nearby
    encrypts links with UKEY2, but PartyPlay accepts every connection without comparing the verification
    code shown on both phones. An active attacker during the handshake is therefore not excluded at the
    transport layer. Join and reconnect tokens still gate seats, so a MITM needs a join token (from the QR)
    or a reconnect token (held by the victim). Planned fix: a confirmation step or verified comparison.
    Unverified on devices.
16. **Nearby is open to anyone in radio range who sees the rendezvous name.** The name is in the QR.
    Anyone who can scan or sniff it can request a connection. Connections over the cap are rejected.

## Status
- **Implemented (host logic, tests in the Dart packages):** join/reconnect rules, token hashing
  and rotation, closeRoom credential wipe, handshake timeout, idempotency, byte budget (ADR-0006),
  connection and message limits, wss pinning (ADR-0004), private views and opaque Joker handles.
- **Implemented in code, not device-tested:** secure storage for credentials, release-only wss
  requirement in the app.
- **Implemented in code, not device-tested:** Nearby transport (ADR-0007) with auto-accept and the
  Nearby-only release path (items 15 and 16 document the trade-off).
- **Planned:** kick hardening (item 1), Nearby authToken confirmation (item 15), pre-auth mitigation (item 2, not yet designed), ERROR rate cap (item 3),
  always-on `sessionId` check (item 4), invite field caps (item 5), avatar charset (item 7),
  adversarial test suite beyond current unit tests.
- **Unverified:** TLS pinning, secure storage, network permissions, Nearby discovery and handshake on
  real devices, and background/lock-screen behaviour on real Android and iOS devices. Real-device testing (T18) is BLOCKED and has not run.

Evidence per item is tracked in `PROGRESS.md`.
