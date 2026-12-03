# ADR-0006: Byte budget below the WebSocket layer

- Status: Accepted (2026-12-03)

## Context
The host accepts plain or TLS WebSocket connections from phones on the LAN. The per-peer message
bucket (`maxMessagesPerSecond`, default 30) counts decoded messages, but it runs above the
WebSocket framing layer. A single peer could still send one very large frame, or a stream of
large frames, and make the host allocate and parse a lot of memory before any message-level
check runs. `maxFrameBytes` (default 64 KiB) limits one message, not the byte rate.

## Decision
- `ByteBudget.forFrameLimit(maxFrameBytes)` builds a token bucket measured in bytes:
  capacity = `2 * maxFrameBytes + 16 KiB`, refill = `2 * maxFrameBytes` bytes per second.
  With the defaults this is a capacity of 144 KiB and a refill of 128 KiB/s.
- `ByteCappedServerSocket` wraps each accepted `HttpServer` upgrade. `ByteCappedSocket` meters
  every incoming chunk through `_Meter`. When a peer overdraws the budget, the socket is destroyed
  and `onTrip` is called. The host drops that peer.
- The budget is created once in `lan_websocket_host_transport.dart` and applied in
  `HttpServer.listenOn` for both `ws` and `wss`, so it is independent of TLS.
- The existing message-level limits stay in place: 30 messages/s per peer (close 1008), binary
  frames refused (1003), oversize UTF-8 payloads (1009), and `maxConnections` 12 including pending
  upgrades (HTTP 503).

## Consequences
- A peer that exceeds roughly 128 KiB/s sustained, or sends a burst above 144 KiB, is cut off at
  the socket. The host process stays up. This is covered by the transport test "huge frame is
  cut off at the socket byte budget, host stays up" in `packages/transport_websocket/test`.
- Legitimate game traffic is small JSON envelopes, so the budget should not be reached in normal
  play. The margin was chosen by reasoning, not measured on devices.
- The limit is a per-connection byte count. It does not limit the number of connections; that is
  handled by `maxConnections`.
- Unverified: behaviour under real Wi-Fi/cellular conditions, TLS record overhead on iOS and
  Android, and whether the budget thresholds need tuning. These are part of the device tests (T18),
  which have not been run.
