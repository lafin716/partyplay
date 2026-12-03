# Game Platform

## Concepts (package `game_core`)
| Concept | Type | Notes |
|---|---|---|
| GameDefinition | const metadata | gameId, gameVersion, displayName/description (i18n keys), thumbnail, min/maxPlayers, estimatedDuration, category, supportsReconnect, settingsSchema |
| GameSettingField | schema entry | boolean / integer(min,max) / choice; `normalize()` rejects bad values → default |
| GameState | opaque immutable | engine-owned; `toJson()` for debugging only — never sent to clients |
| GameCommand | input | `playerId` set by host from the authenticated connection; `turnId` from envelope |
| GameEvent | output | `publicData` to all, `privateData[playerId]` merged only for that player (`dataFor`) |
| GameTransition | output | new state + events + optional `inputLock` (animation window) |
| GameResult | output | ranking (1st first), losers, summary |
| GameEngine | pure rules | init / validate / apply / currentTurnId / publicView / privateView (= PlayerView) / result / checkInvariants / onPause / onResume |
| GameModule | abstract factory | definition + `createEngine()` (modules `implements` it; see `CountdownGameModule`) |
| GameRegistry | injected | register, byId, definitions, playableWith(n) |
| GameSession | host runtime | lifecycle, idempotency, input lock, event ids, stateVersion |
| RandomSource | injected | `SecureRandomSource` (prod) / `SeededRandomSource` (tests) |

## Lifecycle
`created → start() → running ⇄ paused → finished → cleanup()`.
- `start` calls `engine.init` (deal etc.).
- `handle(cmd)`: duplicate commandId → `CommandDuplicate(previous)`; phase check; participant check;
  input lock; `engine.validate`; `engine.apply`; commit (invariants in debug, `stateVersion++`, lock, auto-finish).
- Transient rejections (`GAME_PAUSED`, `INPUT_LOCKED`) are not remembered so a retry with the same commandId can succeed.
- Remembered command window: 512 per session.

## Seats vs turns
`GameSetup.players` is sorted by `seatIndex` (seat i+1 sits to the LEFT of seat i). Games compute their
own turn order from seats (e.g. Joker skips finished players) — seatIndex ≠ turnIndex.

## Rules for game modules
- No Flutter, no IO, no globals, no clock reads (use `GameContext.nowMs`), randomness only from `ctx.random`.
- Never put secrets in `publicData`/`publicView`.
- Error codes use protocol wire values (`NOT_YOUR_TURN`, `STALE_TURN`, `INVALID_COMMAND`, `INVALID_STATE`).
- Implement `checkInvariants`; `GameSession` runs it after every commit under `assert` (debug and tests).

See `docs/guides/NEW_GAME_GUIDE.md` for a step-by-step guide.

## Status
- **Implemented:** all `game_core` types above with unit tests; two modules (`game_joker`, `game_dummy`)
  built against them.
- **Implemented:** host integration through `platform_core`: `RoomHost` creates a `GameSession` for the
  selected `GameModule` (looked up in `GameRegistry`), and `platform_core` only uses `game_core` types.
- **Implemented:** the app maps `gameId` to a UI table in `apps/mobile/lib/features/game/game_screen.dart`
  (Joker only today).
- **Unverified:** game behaviour on real devices. The pure-Dart rules are tested headless.
