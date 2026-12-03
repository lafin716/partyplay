# tools/perf — headless perf measurement

Measures PartyPlay over **real localhost sockets** (`ws` and `wss`) with
`RoomHost` and `RoomClient`. Helpers (`HostedRoom`, `BotPlayer`, `LatencyStats`,
`LatencyRecorder`, `BotCounters`) come from `tools/bot` through a path dependency.

**Scope: every number is a localhost loopback measurement on the machine that
runs the tool. These are not LAN, Wi-Fi, or device numbers.** The JSON records
this in `environment.network`.

## Commands

```bash
cd tools/perf && dart pub get && dart analyze && dart test   # validation
dart run tools/perf/bin/perf.dart --help                     # usage
dart run tools/perf/bin/perf.dart --transport both --json tools/perf/results/<date>-mac-loopback.json
```

Quick smoke (about 1 minute, no 45 s Joker games beyond the ones listed):

```bash
dart run tools/perf/bin/perf.dart --scenario join --join-runs 2 --join-seats 3 --fast-timings
```

Progress goes to stderr. The JSON report (schema `partyplay.perf/1`) goes to
stdout, and to `--json FILE` if given.

## Scenarios

| Scenario | What is timed | Default size |
|---|---|---|
| `join` | Stopwatch around `RoomClient` join: connect start to `JOIN_ACCEPTED` (snapshot included). Guest seats are the target; the host loopback join is reported separately. | 20 rooms × 8 seats (7 guest samples per room) |
| `command` | `GAME_COMMAND` `DRAW_CARD` sent to `COMMAND_ACK` received. Recorded only when the ack arrives. Joker games. | players 2, 4, 8 × 2 games each |
| `resync` | `BotPlayer.dropLink()` (client socket closed) until the client shows `reconnecting` and then `connected` with a snapshot applied. Includes client backoff. | 4 seats, Joker, 10 kills, 3 accepted moves between kills |
| `memory` | `ProcessInfo.currentRss` after setup and after each consecutive game in one room. | 200 countdown games, 4 seats |

Also checked on every run: snapshot parity (host vs every client after each
game, `canonicalJson`), unexpected command errors, and a client-side hand check
(no duplicate non-joker rank and at most one joker in the client's own hand).

## Options

Run `--help` for the full list. Main ones:

- `--transport ws|wss|both` (default `ws`)
- `--join-runs N`, `--join-seats 2..8`
- `--command-players 2,4,8`, `--command-games N`
- `--resync-players 2..8`, `--resync-game joker|countdown`, `--resync-kills N`, `--resync-gap N`
- `--memory-games N`, `--memory-game joker|countdown`, `--memory-players 2..8`
- `--scenario join,command,resync,memory` (subset)
- `--fast-timings` uses the test-shaped `fastTimings()` from `tools/bot`. The default is production `RoomTimings()`. Use production for any number you report.
- `--json FILE`

Exit codes: `0` correctness checks passed, `1` a correctness check failed (see
`failures`), `2` usage error. Performance targets are reported under `targets`
with pass/fail and do **not** change the exit code.

## Targets (spec)

| Id | Target | Measured as |
|---|---|---|
| `command.p95` | ≤ 100 ms | p95 of DRAW_CARD round trip, pooled across player counts |
| `join.p95` | ≤ 3 s | p95 of guest join (connect to `JOIN_ACCEPTED`) |
| `resync.p95` | ≤ 2 s | p95 of socket drop to snapshot applied |
| `memory.growth` | no sustained growth | last-quarter median RSS vs first-quarter median; limit +10 % |

The memory slope (KiB per game, least squares) is also reported.

## JSON shape (summary)

```
{ schema, startedAt, wallClockMs, environment{os,dart,cpus,network},
  config{...}, scenarios{ "ws": {join, command, resync, memory}, "wss": {...} },
  targets[{id, targetMs|targetPct, measuredP95Ms|measuredPct, samples, pass, note}],
  targetsMet, failures[], passed }
```

Percentiles are nearest-rank, from `LatencyStats` in `tools/bot`, rounded to
2 decimals.

## Limitations

- **Loopback only.** No Wi-Fi, LAN, TLS handshake across a real network, or
  mobile radio. Real device latency will be higher.
- **Joker input lock.** `jokerInputLock` is 900 ms in `game_joker` and is not
  configurable from tools. One Joker game takes about 45 s wall clock for 4
  players, so `command` and `resync` use a bounded number of Joker games. A
  200-game Joker soak would take about 2.5 h, which is why `memory` defaults to
  countdown.
- **Command latency** covers the COMMAND_ACK only. State-update fan-out to other
  clients is not measured separately.
- **RSS** is the whole Dart VM process. The host and all in-process bot clients
  share it, so it is not host-only memory.
- **Hand check** looks only at each client's own hand. The client view has no
  card ids and no other hands, so cross-player duplicate detection is not
  possible from outside the host.
- **Resync during a game step:** the victim bot may send a command in flight
  or in the short window before `RoomClient` notices its socket closed. The
  client fails it locally as `notConnected` (the host never applies it). Only
  inside a self-inflicted `dropLink()` window is that counted as expected
  (`expectedErrors["notConnected(own drop)"]`); any other `notConnected` stays
  an unexpected error and fails the run. The first recorded run counted these
  as failures; it is kept as `results/2026-12-02-mac-loopback-prefix.json`.
- Sample counts are small (20 join runs, 10 kills), so p99 is noisy. The report
  includes `max` and `p50` alongside p95.
