# tools/

Developer tooling for PartyPlay. Each entry separates **Implemented**, **Planned**, and **Unverified** (see AGENTS.md).

## bot (`tools/bot`, package `bot_cli`)

Headless bot players and an end-to-end simulator built on the real room layer (`RoomHost`, `RoomClient`) over real WebSocket sockets.

### Implemented

Run from `tools/bot` (the package has its own pubspec):

```bash
cd tools/bot && dart run bin/bot.dart --help
```

| Command | Purpose |
|---|---|
| `host --players N [--game joker\|countdown] [--tls] [--port P]` | Starts a RoomHost on the LAN. The host's own bot joins over loopback with `hostSecret`. Prints `invite: <uri>` on stdout (full, usable by guests) and `invite (masked): ...` on stderr. Guests join with the printed invite. Plays games until SIGINT. |
| `join --invite '<partyplay://...>' [--name X]` | Joins as a bot over `ws`, or `wss` pinned to the invite's `certFingerprint`. Auto-readies, claims its seat, plays random legal moves, ACKs results, and reconnects on link loss. Runs until SIGINT. |
| `sim --players 2..8 --games K [--game joker\|countdown] [--tls] [--json FILE]` | In-process host plus N-1 bot clients over loopback sockets. Plays K full games back to back (lobby -> seating -> game -> result -> ACK -> returnToLobby -> next game). Checks that every client's public snapshot equals the host's after each game. Prints JSON to stdout. |

Exit codes: `0` success, `1` run failed (see `failures` in the JSON), `2` usage error.

#### Bot cadence

* A `Timer.periodic` at `RoomTimings.tickInterval` calls `RoomClient.tick()` (heartbeat, link-loss detection, reconnect backoff) and re-evaluates the policy.
* Every state change from the client also re-evaluates the policy, so a bot acts as soon as it is its turn.
* Each decided move waits a "think" delay of 40 ms before sending.
* After `INPUT_LOCKED` (Joker draw lock) the bot retries after 150 ms.
* `sim` uses `fastTimings()` only in tests. The CLI `sim` command uses `RoomTimings()` defaults unless a timing is set in code.

#### `sim` JSON schema (`partyplay.sim/1`)

Shape example only. The numbers are placeholders, not measurements.

```json
{
  "schema": "partyplay.sim/1",
  "players": 8,
  "games": 20,
  "game": "joker",
  "tls": false,
  "killPlan": null,
  "gamesCompleted": 20,
  "snapshotMatches": 20,
  "snapshotMismatches": [],
  "joinMs": {"count": 7, "p50": 0, "p95": 0, "max": 0},
  "commandLatencyMs": {"count": 0, "p50": 0, "p95": 0, "max": 0},
  "commandLatencyByType": {"DRAW_CARD": {"count": 0, "p50": 0, "p95": 0, "max": 0}},
  "errors": {"expected": {}, "knownGaps": {}, "unexpected": []},
  "movesAccepted": 0,
  "wallClockMs": 0,
  "kills": 0,
  "failures": [],
  "passed": true
}
```

Latencies are milliseconds. Command latency runs from send to COMMAND_ACK (accepted or duplicate). Percentiles are nearest-rank, rounded to two decimals.

#### Error policy

Errors a bot receives are classified in `lib/src/bot_player.dart`:

* **Expected (counted, not failing):** `kExpectedPlayErrors` = `INPUT_LOCKED`, `STALE_TURN`, `NOT_YOUR_TURN`, `GAME_PAUSED`. These are normal races with the host or the Joker draw lock.
* **Known gaps (counted, not failing):** `knownGaps` keyed by `<COMMAND>:<CODE>`. Currently only `ACKNOWLEDGE_RESULT:INVALID_STATE`. The host closes the game session on finish, so ACK after finish is rejected. This is tracked as T19 work and should go away once ACKNOWLEDGE_RESULT is accepted after finish.
* **Unexpected (fails the run):** anything else. Also any snapshot mismatch and any incomplete game.

#### Invite masking

`join` and `host` never print a masked invite to the same stream as the usable one. The stdout `invite:` line carries the full join token, because a guest cannot join without it. Log lines (stderr) use `maskedInvite`, which reduces the `t` parameter to a 4-character prefix via `LogMask.token`. Secrets such as `hostSecret` and `reconnectToken` are never printed.

#### Tests (`tools/bot/test`)

Run with `cd tools/bot && dart test`.

* `joker_ws_2p_test.dart`: 2 players, one full Joker game over ws, snapshot parity.
* `joker_ws_8p_test.dart`: 8 players, one full Joker game over ws, snapshot parity.
* `countdown_wss_test.dart`: 2 players, two countdown games over wss with fingerprint pinning, and a wss join with a wrong fingerprint is rejected.
* `reconnect_kill_test.dart`: 3 players, countdown, guest 0 socket killed after 2 accepted moves. The client reconnects and the game completes.
* `duplicate_command_test.dart`: a raw SET_READY envelope is replayed with the same `commandId`. The host ACKs `duplicate` and does not re-apply it.

#### Known limitation: transport defect

`LanWebSocketClientTransport` closes its incoming controller in `dispose()` while frames can still arrive, which throws `Cannot add new events after calling close`. The bot therefore does not call `RoomClient.dispose()`. It disconnects the transport instead. This lives in `packages/transport_websocket` and is not fixed here.

### Planned

* Shorter Joker lock or a test-only game timing, so the 8-player test fits the 60 s total budget.
* `sim --kill` from the CLI (currently only available through `KillPlan` in tests and code).

### Unverified

* The wss path through `sim --tls` and `host --tls` end to end. Covered by `countdown_wss_test.dart` in `dart test`, not yet by a CLI run.
* Whether `join` survives a real LAN drop (only the loopback kill test exists).
* Behaviour against an Android or iOS host. Only the Dart VM host has been exercised.
