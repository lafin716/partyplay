# Joker (Old Maid) — Rules and Engine Contract

Package: `packages/game_joker` (pure Dart, no Flutter, no platform/transport imports).
Game id: `joker`, game version `1`, 2–8 players, category `card`, reconnect supported.

Status legend: **Implemented** = code and tests in this repo. **Planned** = not built.
**Unverified** = claimed but not checked on real devices or with human players.

---

## 1. Implemented

### 1.1 Deck and deal
- 53 cards: 52 standard cards (4 suits × ranks 1 ace … 13 king) plus 1 joker (`rank 0`, `suit null`).
- The deck is shuffled with the injected `GameContext.random` (`RandomSource`). Same seed ⇒ same game.
- Each card gets an opaque random `cardId` (`nextToken(8)`, unique within the game). The id encodes no face.
- Cards are dealt round-robin from the shuffled deck: `dealt[i % playerCount]`.
- Each hand is then reduced by **automatic pair removal** (see 1.2). Removed pairs are public.

### 1.2 Pair removal
- Two cards of the same rank in one hand form a pair and are removed (public).
- Three of a rank leave one card; four of a rank remove two pairs.
- The joker never pairs.
- Relative order of the remaining cards is preserved.

### 1.3 Turn structure
- The drawer takes one card from the **target**, the nearest unfinished seat to the drawer's **left**
  (next seat index, circular, skipping finished seats).
- Before each turn the target's hand is turned into **handles**: one random opaque token per card
  (`nextToken(8)`, unique). The drawer sees only the handle list (`targetHandles`), never card faces.
- **Handle order is randomized per turn.** The handle list is shuffled with `ctx.random` every time handles
  are generated (each turn, and on `SHUFFLE_HAND` when the sender is the target). Handle position carries no
  information about deal order, draw history, or the position of a card in the target's hand.
- Drawer picks a handle. The target's card with that handle moves to the drawer, then the drawer's
  hand is pair-reduced.
- Turn passes to the nearest unfinished seat to the **left of the drawer**, skipping finished seats.
  If the target is still in the game, the target draws next, so the turn moves left.
- Turn ids: `t<turnNumber>`. `turnNumber` starts at 1 and increments for each new turn.

### 1.4 Starting player
- Setting `startingPlayer`: `seat0` (default) or `random`.
- `seat0`: the first unfinished seat in seat order draws first.
- `random`: uniform over unfinished seats, drawn with `ctx.random.nextInt`.
- The first turn is started by `init`, not by a command.

### 1.5 Finishing and ending
- A player finishes when their hand is empty. Finish ranks are assigned 1, 2, … in the order players
  finish. A player may finish by drawing (drawer emptied by pair removal) or by losing their last card
  (target emptied).
- When one or fewer unfinished players remain, the game ends. The last unfinished player is the **loser**,
  and holds the joker.
- Ranking = finish order followed by the loser. Losers = `[loser]`.
- Summary: `{turns: turnNumber, removedPairs: <count>}`.

### 1.6 Commands

All commands carry `commandId` (idempotency key, handled by `GameSession`) and `playerId` (the
authenticated connection, never a client-supplied id).

| Command | Turn-bound | `data` | Validation order (first failure wins) |
|---|---|---|---|
| `DRAW_CARD` | yes (`turnId` required) | `{handle: String}` | 1 `INVALID_STATE` game finished. 2 `NOT_YOUR_TURN` sender is not the current drawer. 3 `INVALID_COMMAND` `turnId` null. 4 `STALE_TURN` `turnId` ≠ current. 5 `INVALID_COMMAND` handle missing or unknown. |
| `SHUFFLE_HAND` | no | `{}` | 1 `INVALID_STATE` game finished. 2 `INVALID_COMMAND` sender not seated. 3 `INVALID_STATE` sender already finished. |
| `ACKNOWLEDGE_RESULT` | no | `{}` | 1 `INVALID_STATE` game not finished. 2 `INVALID_STATE` already acknowledged. |

Any other command type is `INVALID_COMMAND`.

Session-level rejections (from `GameSession`, not the engine): `INVALID_STATE` (not started or cleaned up),
`GAME_PAUSED`, `NOT_ALLOWED` (not a participant), `INPUT_LOCKED` (within the draw input lock), and
duplicate `commandId` (`CommandDuplicate`, state unchanged).

Semantics:
- `SHUFFLE_HAND` is allowed at any time while the game runs, by any unfinished seat, and does not
  consume a turn. It reshuffles the sender's hand. If the sender is the current target, handles are
  regenerated, so the drawer cannot track cards across a reshuffle.
- `ACKNOWLEDGE_RESULT` records that a player has seen the result. It emits **no event** (see Planned,
  section 2.4).
- `DRAW_CARD` returns `inputLock = 900 ms` (`jokerInputLock`). `GameSession` rejects commands during this
  window with `INPUT_LOCKED`, so clients can animate the card flight.

### 1.7 Events

Every event is `{type, publicData, privateData}`. Private data is merged only for the named player via
`GameEvent.dataFor(playerId)`, which returns `{...publicData, 'private': <that player's privateData>}`.
Secrets (card faces, card ids) live only in `privateData`.

| Event | When | `publicData` | `privateData` |
|---|---|---|---|
| `PAIR_REMOVED` | initial deal and each draw | `{playerId, rank, suits: [String, String]}` | none |
| `PLAYER_FINISHED` | a hand empties | `{playerId, finishRank}` | none |
| `GAME_STARTED` | first, only if the game runs | `{playerCount, startingPlayerId}` | none |
| `TURN_STARTED` | new turn | `{turnId, currentPlayerId, targetPlayerId}` | none |
| `CARD_TRANSFERRED` | a draw | `{turnId, drawerId, targetId}` | drawer: `{card: {cardId, rank, suit, joker}, handleIndex}`; target: `{removedCardId}` |
| `TURN_FINISHED` | end of a draw | `{turnId}` | none |
| `HAND_SHUFFLED` | a shuffle | `{playerId, cardCount}` | none |
| `GAME_FINISHED` | game end | `{ranking: [String], loserId}` | none |

Notes:
- `CARD_TRANSFERRED` publicly reveals only that a card moved between two seats. The face goes only to the
  drawer, and the target learns which card id left.
- The event order for a draw is `CARD_TRANSFERRED`, optional `PLAYER_FINISHED` (target), `PAIR_REMOVED`
  (drawer, zero or more), optional `PLAYER_FINISHED` (drawer), `TURN_FINISHED`, then `TURN_STARTED` or
  `GAME_FINISHED`. The `PLAYER_FINISHED` for the target can come before `PAIR_REMOVED`, and the drawer's
  `PLAYER_FINISHED` comes after its pairs.
- `GAME_FINISHED` is the only end-of-game event. `ranking` duplicates the `result` ranking.

### 1.8 Views

`publicView(state)` (identical for every viewer):

```
{
  gameId: 'joker',
  turnId: 't<n>' | null,          // null after finish
  phase: 'PLAYING' | 'FINISHED',
  currentPlayerId: String | null,
  targetPlayerId: String | null,
  players: [ {playerId, seatIndex, nickname, cardCount, finished, finishRank} ],
  removedPairs: [ {playerId, rank, suits} ],
  finishOrder: [String],
  loserId: String | null,
  ranking: [String] | null,       // set when finished
  acks: [String],                 // sorted playerIds that acknowledged
  rules: {startingPlayer: 'seat0' | 'random'}
}
```

`privateView(state, playerId)`:

```
{
  playerId: String,
  hand: [ {rank, suit, joker} ],        // owner's own faces only; [] for unseated ids
  isCurrentDrawer: bool,                // false after finish
  targetHandles: [String]               // drawer only, in handle order; [] otherwise
}
```

The public view never contains card ids, handles, or faces. The engine tests check this by encoding the
view to JSON and searching for card-id prefixes.

### 1.9 Result
`result(state)` is `null` until finished, then `GameResult(ranking, losers: [loser], summary)`.

### 1.10 Invariants
`checkJokerInvariants` (in `joker_invariants.dart`) throws `StateError("joker invariant: ...")` when:
- a card id is duplicated across hands and removed pairs;
- a finished seat still holds cards;
- a hand holds two cards of one non-joker rank (between turns);
- a removed pair contains the joker, differing ranks, or duplicate ids;
- the total of hand cards and removed-pair cards is not 53;
- the joker count in hands is not exactly 1;
- `finishOrder` disagrees with the seats' `finishRank`;
- a finished game does not have exactly one unfinished seat, or the loser does not hold the joker, or
  indices/handles remain set;
- a running game has fewer than 2 unfinished seats, `turnNumber < 1`, acks before finish, an invalid or
  finished drawer/target, drawer == target, or a handle count that does not match the target hand, or a
  handle that does not map to a target card.

`GameSession` runs `checkInvariants` in debug builds (via `assert`) after every commit. The simulation
runs it after every transition.

### 1.11 Settings
| Key | Type | Default | Values |
|---|---|---|---|
| `startingPlayer` | choice | `seat0` | `seat0`, `random` |

### 1.12 Simulation (bot play)

`runJokerSimulations` plays complete games through `GameSession` with a bot that picks a random handle,
with random shuffles (probability 1/8 per turn) and injected noise: a duplicate `commandId`,
a wrong player, a stale turn, an unknown handle, a draw during the input lock, and a double ack or a draw
after finish. Each noise command must be refused with its exact code and must not change `stateVersion`.
The game count is `10,000` in the test suite (`test/simulation_test.dart`) and runnable via
`dart run bin/simulate.dart --games N --seed S`.

Measured (`dart run bin/simulate.dart --games 10000 --seed 1`, on the development machine): runtime about
13 s, 0 invariant or noise failures, 2,912,635 noise refusals, 72,536 shuffles. Average draws (turns) by player count,
where the bot picks handles uniformly at random:

| Players | Games | Avg turns | Min | Max |
|---|---|---|---|---|
| 2 | 1429 | 7.87 | 1 | 18 |
| 3 | 1429 | 21.26 | 6 | 55 |
| 4 | 1429 | 36.85 | 10 | 78 |
| 5 | 1429 | 58.01 | 19 | 144 |
| 6 | 1428 | 73.54 | 21 | 198 |
| 7 | 1428 | 96.57 | 30 | 263 |
| 8 | 1428 | 113.75 | 37 | 305 |

These are random-bot numbers, not a strategy baseline. They say nothing about human game length.

---

## 2. Planned

1. **Configurable joker count and direction.** v1 fixes one joker and leftward turns. The `JokerRules`
   class is the place to add `direction` and `jokerCount`. Changing either changes the deck, the
   invariants (`jokers != 1`), and the turn function, so it needs a rule-doc update and tests together.
2. **Human-facing timing.** The 900 ms input lock is a host-side guess. It is not tuned against card
   animation in `game_joker_ui`.
3. **Hidden-pair variant.** Currently every client sees `PAIR_REMOVED` with rank and suits. Whether a
   variant that hides pair details is wanted has not been decided.
4. **Result acknowledgement event.** `ACKNOWLEDGE_RESULT` currently emits nothing. See the proposed
   `game_core` change in section 4.

---

## 3. Unverified

- Behavior under real network latency, reconnect, and pause/resume while the game is running. The engine
  implements `onPause`/`onResume` as no-ops, and `GameSession` does the pause gating. Only the session-level
  tests in `game_core` cover that path.
- Human play: turn length, pacing, and whether a 2–8 player table is fun. Simulation numbers use random
  bots.
- Fairness of random shuffles on the host device. The engine uses `SecureRandomSource` in production, and
  this was not tested on device.
- Behavior when a bot sends a legal draw during another player's input lock. The simulation covers this
  with `INPUT_LOCKED` checks, but not with real clocks.

---

## 4. Engine contract notes (for game_core)

- `ACKNOWLEDGE_RESULT` changes state but emits no event, so other clients learn of new `acks` only on the
  next `publicView` fetch. The host should broadcast a state snapshot or the contract should allow a
  result-ack event.
- `GameEngine` default `onPause`/`onResume` bodies are not inherited by `implements`. Joker overrides both
  explicitly. Options: make the default methods part of a mixin, or document that every engine must
  override them.
