# ADR-0005: Host-authoritative room layer with loopback host client and manual tick

- Status: Accepted (2026-12-02). Updated 2026-12-03: reconnect tokens are hashed and rotated; app wiring of `tick()` exists; room-ended UI is Planned.

## Context
PartyPlay runs on one phone that also hosts the WebSocket server. Other phones join over the LAN.
Game rules (`game_core`, `game_joker`) must stay pure and deterministic, and the room layer
(`platform_core`) must not know which game is running. Players can drop and rejoin mid-game, so
the room needs reconnect tokens, a reconnect grace period, and pause and resume. The team also needs
to test all of this headlessly, without Flutter and without real sockets.

## Decision
- **Star topology, host authoritative.** `RoomHost` owns the room state, the seating, and the game
  session. Clients send commands and render what the host sends back. Clients never change state on
  their own.
- **Identity from the connection.** A peer is bound to a `playerId` at JOIN or RECONNECT. The
  `playerId` in any later envelope is ignored. Commands from unbound peers get `NOT_AUTHENTICATED`.
- **Loopback host client.** The host's own UI uses `RoomClient` over the same transport, joined
  with the host secret. It goes through the same command pipeline as remote clients. There is no
  backdoor for the host UI.
- **Pure, injected dependencies.** `platform_core` takes `HostTransport` / `ClientTransport`,
  `GameRegistry`, `RoomTimings`, a clock and a random source as constructor arguments. It imports
  no Flutter and no `dart:io` socket types, and it has no global singletons.
- **Serialized commands.** The host runs every command through `CommandQueue`, a FIFO chain. Each
  command is validated and applied first, and the messages go out only after the state is
  committed (commit before announce). Outcomes are kept per player, keyed by `playerId` + `commandId`,
  capped at the last 512, so a duplicate from the same player is answered and never re-applied. Transient rejections (`GAME_PAUSED`,
  `INPUT_LOCKED`) are not remembered.
- **Manual `tick()` for time.** Heartbeats, grace periods, and reconnect backoff are driven by
  `RoomHost.tick()` and `RoomClient.tick()` using an injected clock. Tests advance the clock
  explicitly. `RoomHost` timers are off by default (`startTimers: false`). `fake_async` is not used.
  The app calls `host?.tick()` and `c.tick()` from its room controller (Implemented in code).
- **Game-agnostic room layer.** `platform_core` resolves a game only through `GameRegistry` and
  `GameModule`. Its tests use a small `turn_game` module in `test/support`, not a real game.

## Consequences
- Every game rule is testable without a device. The lifecycle tests (link loss, reconnect, grace
  expiry, heartbeat timeout) run in milliseconds.
- The host UI pays a loopback round-trip for every action. This is acceptable on one device, and it
  keeps the host and remote clients on one code path, so the host cannot cheat by skipping
  validation.
- The caller must drive `tick()` in production. Forgetting it stops heartbeats and grace expiry.
  The app wiring exists in code; its behaviour on devices is Unverified (T18).
- Reconnect tokens are stored only as SHA-256 hashes on the host and compared in constant time.
  They are rotated on every reconnect, and the hashes are cleared on room close (Implemented).
- Host migration is out of scope. If the host process dies, the room ends. Clients go to
  `reconnecting` and retry with backoff. A "room ended" UI state is Planned, not implemented.