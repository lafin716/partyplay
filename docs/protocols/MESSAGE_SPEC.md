# MESSAGE_SPEC — PartyPlay wire protocol v1

Source of truth in code: `packages/protocol` (`envelope.dart`, `message_type.dart`,
`error_code.dart`, `payloads/payloads.dart`, `invite.dart`), `packages/platform_core`
(host and client behaviour), `packages/transport_websocket` (frame limits).

## Status
- **Implemented (protocol):** envelope encode/decode and validation, message type registry,
  error codes, freezed payload models (including the T04 additions: `CommandAckPayload`,
  `SetReadyPayload`, `SelectGamePayload`, `KickPlayerPayload`, `PlayerEventPayload`,
  `RoomClosedPayload`), QR invite parse/serialize, `LogMask`. Unit-tested in `packages/protocol/test`.
- **Implemented (transport):** frame size limit (1009), rate limit (1008), text-only frames (1003),
  ws/wss with fingerprint pinning (`packages/transport_websocket`, ADR-0004).
- **Implemented (room layer, platform_core):** join and reconnect handshakes with token rotation,
  peer-bound identity, COMMAND_ACK / ERROR replies keyed by `commandId`, duplicate-command
  replay, per-recipient sequence on event and snapshot kinds, PING/PONG, client heartbeat,
  reconnect grace with GAME_PAUSED / GAME_RESUMED, kick and leave, ROOM_CLOSED.
  Covered by the platform_core test suite (see the T04 report).
- **Partial:** `sessionId` on RECONNECT_REQUEST is checked only when the client sends it
  (Implemented); a missing `sessionId` is accepted.
- **Planned:** GAME_EVENT `data.private` merge (not implemented in platform_core; depends on the
  game module); game-level client dedupe by `eventId` (UI layer).
- **Corrected:** JOIN does not re-attach an existing `clientInstanceId`; it is rejected with
  `NOT_ALLOWED` ("already in room; reconnect instead"). Reconnect tokens are stored only as
  SHA-256 hashes on the host and are rotated on every reconnect (Implemented).
- **Unverified:** behaviour on real phones and networks (T18); the exact frame order of a
  command's GAME_EVENT / STATE_SNAPSHOT / PRIVATE_STATE_SNAPSHOT burst on a real link.

## Transport
- One WebSocket connection per client, at `ws(s)://<host>:<port>/ws`. Only text frames are accepted;
  a binary frame closes the connection with code 1003 (Implemented).
- Each frame holds one UTF-8 JSON object, at most `kMaxMessageBytes` = 64 KiB. Larger frames close
  the connection with 1009 (Implemented). A peer that sends too fast is closed with 1008
  (token bucket, 30 messages/s, Implemented). Below that, a byte budget (ADR-0006) cuts off a
  connection that overdraws bytes per second, before the frame is parsed (Implemented, tested at
  socket level). The host also answers over-limit messages with ERROR `RATE_LIMITED` (Implemented).
- In the memory transport used by platform_core tests, an oversized frame closes the link before
  the codec runs, so the host never sends MESSAGE_TOO_LARGE for it. The codec-level check still
  returns MESSAGE_TOO_LARGE for oversized text (Implemented, tested at codec level).
- Release builds use `wss` with an ephemeral self-signed EC P-256 certificate. The
  SHA-256 fingerprint of its DER encoding is carried in the QR code as `f=`, and the client
  rejects any other certificate. There is no trust-all mode (ADR-0004).

## Envelope
| Field | Type | Notes |
|---|---|---|
| protocolVersion | int | `kProtocolVersion` = 1. Mismatch ⇒ `PROTOCOL_VERSION_MISMATCH` |
| messageId | string | unique per message (sender generated) |
| messageType | string | SCREAMING_SNAKE wire name; unknown ⇒ `UNKNOWN_MESSAGE_TYPE` |
| roomId / sessionId | string? | room and game-session scope |
| playerId | string? | **never trusted** on client→host messages. Identity is the peer bound at JOIN or RECONNECT (Implemented, tested: a forged playerId gets NOT_AUTHENTICATED) |
| commandId | string? | required on commands; idempotency key. Missing ⇒ MALFORMED_MESSAGE |
| sequence | int? | host→client, monotonic **per recipient**. Set on event and snapshot kinds only |
| stateVersion | int? | host room state version after the change (room-wide) |
| turnId | string? | game turn the command targets; stale ⇒ `STALE_TURN` |
| timestamp | int | epoch ms (informational, not used for ordering) |
| payload | object | type-specific, see below |

## Message kinds and types
Kinds: command (client→host), event, snapshot, response, error (host→client).

| Group | Types |
|---|---|
| connection | JOIN_REQUEST, JOIN_ACCEPTED, JOIN_REJECTED, RECONNECT_REQUEST, RECONNECT_ACCEPTED, RECONNECT_REJECTED, LEAVE_ROOM, PING, PONG |
| lobby | PLAYER_JOINED, PLAYER_LEFT, PLAYER_READY, SET_READY, UPDATE_PROFILE, KICK_PLAYER, CLOSE_ROOM, ROOM_CLOSED |
| seating | SEAT_ASSIGNMENT_START, SEAT_ASSIGNMENT_STARTED, SEAT_CLAIM, SEAT_ASSIGNED, SEAT_UNDO, SEAT_RESET, SEAT_REORDER, SEAT_CONFIRM, SEAT_ORDER_CONFIRMED |
| game lifecycle | SELECT_GAME, GAME_SELECTED, START_GAME, GAME_STARTED, GAME_COMMAND, GAME_EVENT, GAME_PAUSED, GAME_RESUMED, GAME_FINISHED, ABORT_GAME, RETURN_TO_LOBBY |
| state sync | STATE_SNAPSHOT, PRIVATE_STATE_SNAPSHOT, REQUEST_SNAPSHOT, COMMAND_ACK |
| error | ERROR |

Host-only commands are rejected with `NOT_ALLOWED` when another player sends them (Implemented):
SEAT_ASSIGNMENT_START, SEAT_UNDO, SEAT_RESET, SEAT_REORDER, SEAT_CONFIRM, SELECT_GAME, START_GAME,
KICK_PLAYER, CLOSE_ROOM, ABORT_GAME, RETURN_TO_LOBBY.

Kick and leave during a game are rejected with `INVALID_STATE` (Implemented, tested).

## Key payloads
- **JOIN_REQUEST** `{joinToken, profile{nickname, avatarId}, clientInstanceId, hostSecret?}`.
  `hostSecret` is used only by the host's own loopback join (ADR-0003). Nickname is trimmed and
  capped at 20 characters by the host; the app profile screen caps input at 12 (Implemented).
  `avatarId` is only checked for non-empty; no charset rule exists yet (Planned).
- **JOIN_ACCEPTED** `{playerId, reconnectToken, isHost, room: RoomSnapshot}`. A new reconnect
  token is issued on every join or reconnect (Implemented, tested). The host keeps only its SHA-256 hash.
- **RECONNECT_REQUEST** `{playerId, reconnectToken, clientInstanceId, lastReceivedSequence, stateVersion}`.
  The host checks roomId, playerId, reconnectToken (constant-time hash compare), clientInstanceId,
  kicked state and expiry (Implemented). `sessionId` is checked only when sent (Partial).
- **GAME_COMMAND** `{gameId, type, data}`. Example (Joker):
  `{type: DRAW_CARD, data: {handle}}`, `SHUFFLE_HAND`, `ACKNOWLEDGE_RESULT`. The turn-game test
  module uses `{type: play, data: {card}}`.
- **GAME_EVENT** `{gameId, eventId, type, data}`. `eventId` comes from the game session
  (`StampedEvent`, game_core) and is monotonic within a session. Private merge into
  `data.private` is Planned (see Status).
- **STATE_SNAPSHOT** = RoomSnapshot `{roomId, hostPlayerId, maxPlayers, phase, players[],
  seating{active, order[], confirmed}, game?{sessionId, gameId, gameVersion, status, publicState}, pause?}`.
  `phase` is one of `lobby, seating, inGame, result`.
- **PRIVATE_STATE_SNAPSHOT** `{sessionId, gameId, view}`. Sent only to its owner (Implemented).
- **COMMAND_ACK** `{commandId, status: accepted|duplicate}` (Implemented). Rejections are sent as
  ERROR with `relatesTo` set to the command's `commandId`.
- **GAME_PAUSED** `{waitingForPlayerIds[], ...}` lists the players the host is waiting for.
- **ERROR** `{code, message, details?}`. `code` is an `ErrorCode` wire value.

## Error codes
See `error_code.dart`. Client-only codes (CONNECTION_TIMEOUT, HOST_UNREACHABLE,
NETWORK_PERMISSION_DENIED, CERTIFICATE_MISMATCH, INVALID_INVITE) are never sent on the wire.
`ErrorCode.fromWire` maps unknown codes to `internal`. The UI maps every code to a localized message.

## QR invite
`partyplay://join?v=1&r=<roomId>&h=<ip1,ip2,ip3>&p=<port>&t=<joinToken>&m=<maxPlayers>&s=<ws|wss>&f=<sha256hex>&n=<nearbyName>`

- `h` lists up to 3 RFC 1918 candidate addresses; the client races them.
- `t` is the join token (30 min TTL, rotatable). It is separate from each player's reconnect token.
- `f` is required when `s=wss`.
- `n` (optional, Implemented, ADR-0007) is the host's Nearby Connections rendezvous name, `[A-Za-z0-9]{6,32}`.
  Clients try Nearby first when `n` is present, then the LAN addresses in `h`/`p`.
- When `n` is present and `h` has no valid IPv4 address, `h` and `p` may be omitted (Nearby-only room).
  Otherwise `p` and at least one valid `h` are required. Older parsers ignore `n`.
- A release client refuses an invite only when it has a LAN route and `s` is not `wss` (`hasLan && !secure`).

## Idempotency and ordering
- The host processes all commands on a single serialized queue (Implemented, `CommandQueue`).
- The host remembers command outcomes per player, keyed by `playerId` + `commandId`, capped at the
  last 512 entries (Implemented, `_maxRememberedCommands` in `room_host.dart`). A repeated commandId
  from the same player returns
  `COMMAND_ACK{status: duplicate}` for an accepted command, or the original ERROR for a rejected
  one. It is never re-applied. The game session keeps its own duplicate memory (512 entries).
- Transient rejections (`GAME_PAUSED`, `INPUT_LOCKED`) are not remembered, so a retry can succeed
  (Implemented).
- Sequence numbers are per recipient and apply to event and snapshot kinds only. A client that
  sees a gap sends REQUEST_SNAPSHOT (Implemented, tested by the client's `_acceptSequence`).
- ROOM_CLOSED is sent through the same sequencing helper as other host messages, so it carries
  `sequence` and `stateVersion`. This differs from the earlier rule that only events and snapshots
  are sequenced. Delivery is best-effort (Implemented; the spec wording is corrected here).
- WebSocket guarantees order within one connection only. After a reconnect, consistency comes
  from snapshots (see STATE_SYNC.md), not from replaying events. The replaced link is closed.
  Whether in-flight command outcomes on the replaced link are dropped is Unverified.

## Logging
`LogMask` (protocol) defines the redaction rules for joinToken, reconnectToken, hostSecret, handles
and card faces, and `LogMask.token()` keeps 4 characters. Its only production call site is the bot
CLI (`tools/bot/lib/src/cli.dart`); the libraries do not log. It is not applied to all logs, so
treat "masked everywhere" as Not implemented. `RoomCredentials.toString()` does not reveal the
reconnect token (Implemented, tested).
