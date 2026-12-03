# Countdown ("숫자 피하기") — Rules and Engine Contract

Package: `packages/game_dummy` (pure Dart, depends only on `game_core`).
Game id: `countdown`, game version `1`, 2–8 players, category `test`, reconnect supported.

Purpose: a minimal game that proves the module extension path (definition, module, engine,
views, simulation) without touching `platform_core` or `transport`.

Status legend: **Implemented** = code and tests in this repo. **Planned** = not built.
**Unverified** = claimed but not checked on real devices or with human players.

---

## 1. Implemented

### 1.1 Setup
- Counter starts at **21**.
- Players are the setup players in seat order. Seat 0 takes first. No randomness is used by the rules.
- Player count 2–8. Outside that range `init` throws `ArgumentError`.
- No settings (`settingsSchema` is empty).

### 1.2 Turns and loss
- On a turn, the current player takes **1, 2, or 3** from the counter. The amount may not exceed
  the counter, so the largest legal take is `min(3, counter)`.
- Turns pass to the next seat in circular order.
- The player whose take brings the counter to **0** loses. The game ends immediately.
- Turn ids: `t<turnNumber>`. `turnNumber` starts at 1 and increases by 1 for each accepted TAKE.

### 1.3 Commands

| Command | Turn-bound | `data` | Validation order (first failure wins) |
|---|---|---|---|
| `TAKE` | yes (`turnId` required) | `{amount: int}` | 1 `INVALID_COMMAND` unknown type (not `TAKE`). 2 `INVALID_STATE` game finished. 3 `NOT_YOUR_TURN` sender is not the current player. 4 `INVALID_COMMAND` `turnId` null. 5 `STALE_TURN` `turnId` ≠ current. 6 `INVALID_COMMAND` `amount` not an int in `1..maxTake`. |

Notes:
- Unknown command types are checked first, so a wrong type is `INVALID_COMMAND` even after finish.
- Session-level rejections come from `GameSession`, not the engine: `INVALID_STATE` (not started),
  `GAME_PAUSED`, `NOT_ALLOWED` (not a participant), `INPUT_LOCKED` (not used here: no input lock),
  and a duplicate `commandId` (`CommandDuplicate`, state unchanged).

### 1.4 Events

Every event is `{type, publicData, privateData}`. This game has no private data.

| Event | When | `publicData` |
|---|---|---|
| `GAME_STARTED` | `init`, first | `{playerCount, counter: 21, startingPlayerId}` |
| `TURN_STARTED` | start of each turn (including the first) | `{turnId, currentPlayerId, counter, maxTake}` |
| `TAKEN` | each accepted TAKE | `{turnId, playerId, amount, counter}` (`counter` after the take) |
| `GAME_FINISHED` | the take that reaches 0 | `{ranking: [String], loserId}` |

Order for a normal take: `TAKEN`, `TURN_STARTED`. For the losing take: `TAKEN`, `GAME_FINISHED`
(no `TURN_STARTED`).

### 1.5 Views

`publicView(state)` (identical for every viewer):

```
{
  gameId: 'countdown',
  turnId: 't<n>' | null,          // null after finish
  phase: 'PLAYING' | 'FINISHED',
  currentPlayerId: String | null, // null after finish
  counter: int,                   // 0..21
  maxTake: int,                   // 0 after finish
  turnNumber: int,
  players: [ {playerId, seatIndex, nickname} ],
  loserId: String | null,
  ranking: [String] | null        // set when finished
}
```

`privateView(state, playerId)`:

```
{
  playerId: String,
  isCurrentPlayer: bool,
  allowedAmounts: [int]           // 1..maxTake for the current player; [] otherwise
}
```

### 1.6 Ranking and result
- Ranking = non-losers in seat order, then the loser. Example: 3 players, p1 loses → `[p0, p2, p1]`.
- `result(state)` is `null` until finished, then `GameResult(ranking, losers: [loser], summary: {turns: turnNumber})`.

### 1.7 Invariants
`checkCountdownInvariants` throws `StateError("countdown invariant: ...")` when:
- player count is outside 2..8;
- counter is outside 0..21, or `turnNumber < 1`;
- finished with counter ≠ 0, `currentIndex` set, or a loser that is not a player;
- running with counter < 1, or `currentIndex` out of range.

`GameSession` runs `checkInvariants` in debug builds via `assert`. The simulation runs it after every transition.

### 1.8 Simulation
`runCountdownSimulations` plays complete games through `GameSession`. A bot takes a seeded random legal
amount. Each turn it also sends noise: a wrong player (`NOT_YOUR_TURN`), a stale turn id (`STALE_TURN`),
and an amount above `maxTake` (`INVALID_COMMAND`). It also resends the last accepted commandId
(`CommandDuplicate`, no state change), and after finish sends a TAKE (`INVALID_STATE`).

The simulation checks that takes sum to 21, that the ranking covers every player, and that the loser is last
in the ranking. Game i uses seed `seed + i * 7919` and player count `2 + i % 7`.

Measured (`dart run bin/simulate.dart --games 10000 --seed 1`): runtime about 0.5 s, 535,810 noise refusals,
0 failures. Average takes per game: about 10.9 for every player count. Each take is 1–3 and the counter is 21,
so a game lasts 7–21 takes. These numbers come from a random bot and say nothing about human play.

### 1.9 Tests (`packages/game_dummy/test`)
- `countdown_engine_test.dart`: definition and module, init, validate (every code), apply (transfer,
  wrap-around, loss, ranking), result, views (including JSON encoding), invariants.
- `countdown_simulation_test.dart`: 300 seeded games with noise, reproducibility, 200 no-noise games with
  takes in 7..21, argument checks.

Run with `dart test` in `packages/game_dummy`.

---

## 2. Planned
1. A configurable counter start and take limit as settings (`settingsSchema`). Changing either changes the
   invariants and the views, so it needs a doc update and tests together.
2. A UI module in `game_dummy_ui` (not started). This package has no Flutter code.

## 3. Unverified
- Network behaviour, reconnect, and pause/resume during a game. Only the `game_core` session tests cover
  pause gating. `onPause` returns the state unchanged and `onResume` returns no events.
- Human play: whether the game is fun, and how long a table takes.
- Real-clock behaviour: the countdown has no input lock.
