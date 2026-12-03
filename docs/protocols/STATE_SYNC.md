# STATE_SYNC — how clients stay consistent

## Status
- **Implemented (game_core):** `GameSession` covers state version counting, event stamping,
  input lock and idempotency, and has unit tests. Engines produce public and private views
  (game_joker, game_dummy).
- **Implemented (platform_core, T04):** host command pipeline with commit-then-announce,
  room-wide `stateVersion`, per-recipient sequence, private snapshot per player, pause on
  link loss, reconnect within grace with resume, grace expiry that aborts the game with
  `player_timeout`, client-side sequence-gap detection that requests a snapshot.
- **Partial:** sessionId check on reconnect (only when the client sends a sessionId).
- **Planned:** client "room ended" state after heartbeat timeout (currently the client goes
  to `reconnecting`); `data.private` merge for events; client dedupe of animations by `eventId`.
- **Unverified:** resync latency target (< 2 s) on real devices (T14, T18); the send order of
  GAME_EVENT / STATE_SNAPSHOT / PRIVATE_STATE_SNAPSHOT bursts on a real link; the input-lock
  path end to end (`GameTransition.inputLock` → INPUT_LOCKED is not covered by platform_core tests).

## Principles
1. **The host is authoritative.** A client never changes game state on its own. It sends a
   command and renders whatever the host sends back.
2. **Commit before announcing.** The host validates and applies a command, increments
   `stateVersion`, and only then emits messages (Implemented).
3. **Snapshots are the truth; events only drive animation.** The target send order after an
   accepted command is:
   1. `GAME_EVENT`s (each with its own eventId). Private data goes only to the entitled player.
   2. `STATE_SNAPSHOT` (public, to everyone).
   3. `PRIVATE_STATE_SNAPSHOT` (to each player, with their own view only).
   The per-recipient sequence and snapshot delivery are Implemented. The exact order of this
   burst is Unverified.
4. **Animation is cosmetic.** Clients play animations keyed by `eventId`. Completing an animation
   is never a condition for committing state. Instead, the host may set a short *input lock*
   (`GameTransition.inputLock`); turn commands during the lock get `INPUT_LOCKED`. The host never
   remembers INPUT_LOCKED, so a retry works (Implemented). The end-to-end path is Unverified.
5. **Rendering after missed events.** A client that missed events, resumed from background, or
   reconnected renders directly from the latest snapshots and skips the animations. Clients
   ignore events whose eventId they have already played. The eventId dedupe is Planned (UI layer).

## Versions and sequences
- `stateVersion` is room-wide and goes up on every committed change: lobby, seating, and game
  (including pause and resume) (Implemented).
- `sequence` is assigned per recipient and is monotonic per connection lifetime. It is set on
  event and snapshot kinds only. The client reports `lastReceivedSequence` when it reconnects
  (Implemented).
- If a client sees a gap in `sequence`, it sends `REQUEST_SNAPSHOT` (Implemented). A regression
  in `stateVersion` is dropped as stale (Implemented).

## Disconnect and reconnect
- Connection states on the client are `idle`, `connecting`, `connected`, `reconnecting`,
  `closed` and `failed`. Heartbeat runs every 3 s; a peer is suspect after 10 s; the reconnect
  grace period is 60 s. Reconnect backoff starts at 1 s and caps at 8 s. These are initial
  values and need tuning on devices (Implemented as constants in `RoomTimings`).
- When a game participant drops, the host pauses the session (GAME_PAUSED with
  `waitingForPlayerIds`) and tells everyone (Implemented, tested).
- RECONNECT_REQUEST is validated against roomId, playerId, reconnectToken (hashed compare), clientInstanceId,
  kicked state and expiry (Implemented). sessionId is checked only when sent (Partial).
  - On success the old connection is closed and replaced (Implemented, tested by the
    token-rotation test). Dropping that connection's queued commands is Unverified.
  - The host then sends RECONNECT_ACCEPTED, the latest STATE_SNAPSHOT and that player's
    PRIVATE_STATE_SNAPSHOT (Implemented).
  - The game resumes when nobody is missing any more (GAME_RESUMED, Implemented, tested).
  - A reconnect token is rotated on every successful reconnect (Implemented, tested).
- When the grace period expires, the host aborts the game with `player_timeout` and returns to
  the lobby (Implemented, tested). There is no card redistribution and no host migration in the MVP.
- If the host process dies, the state is lost. Currently a client that loses the host goes to
  `reconnecting` and keeps retrying with backoff. The "room ended" UI after the heartbeat
  timeout is Planned.
- Reconnect tokens are not stored in plain form on the host: the host keeps a SHA-256 hash and
  compares in constant time (Implemented). The client keeps the token in secure storage on the
  app side (device behaviour Unverified). On room close the host clears the hashes and the join secrets.

## Private state
Never broadcast private state and hide it in the UI. Each `PRIVATE_STATE_SNAPSHOT` is built
per player by `engine.privateView(state, playerId)` (Implemented in platform_core; tested with
the turn-game module). In Joker, card handles are opaque random tokens. They are regenerated
whenever cards change owner or a hand is shuffled, and they are listed in random order, so a
handle's position reveals nothing. This rule is Implemented in `game_joker` (`joker_engine.dart`:
handles are regenerated on the target's SHUFFLE_HAND and at turn start). `platform_core` does not
verify it; a stale handle is rejected by the engine with INVALID_COMMAND `unknown handle`.
