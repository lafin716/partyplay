# Adding a New Game

Reference implementation: `packages/game_dummy` (smallest) and `packages/game_joker` (full).

1. **Create the rules package** (pure Dart): `dart create -t package packages/game_<id>`; depend only on
   `game_core` (path dependency). SDK `^3.6.0`.
2. **Define metadata**: a `const GameDefinition` with a unique stable `gameId`, `gameVersion`, i18n keys for
   name/description, thumbnail asset key, min/max players, estimated duration, category,
   `supportsReconnect`, and `settingsSchema` (`GameSettingField`s).
3. **Implement `GameEngine`** (`extends GameEngine` so the defaults for `checkInvariants`, `onPause`,
   `onResume` are inherited; with `implements` every hook must be overridden):
   - `init(setup, ctx)` – build the initial immutable state from `setup.players` (sorted by seat) using only
     `ctx.random` for randomness; return a `GameTransition` with the initial events.
   - `validate` – return `CommandRejection(code, [message])` (`code` is a protocol wire value such as
     `NOT_YOUR_TURN`, `STALE_TURN`, `INVALID_COMMAND`) for wrong player, stale `turnId`, bad data; return
     `null` when the command is valid.
   - `apply` – return a new state + events (+ `inputLock` for animations). Never mutate the input.
   - `currentTurnId` – must change every turn.
   - `publicView` – only information every player may see. `privateView(pid)` – only that player's secrets.
   - `result` – non-null when finished. `checkInvariants` – throw `StateError` on corruption; `GameSession`
     runs it after every commit under `assert` (debug and tests).
4. **Module**: `class XGameModule implements GameModule` (the existing modules use `implements`; see
   `CountdownGameModule` in `packages/game_dummy`). It exposes `definition` and `createEngine()`.
5. **Tests**: rule unit tests + a seeded simulation driving the engine through `GameSession` with bots
   (see `game_dummy/test`). Assert invariants after every step and that private data never leaks.
6. **Docs**: `docs/game-rules/<ID>_RULES.md` with Implemented / Planned / Unverified.
7. **UI**: a Flutter widget package `packages/game_<id>_ui` (or a folder in the app for tiny games) that
   renders from `publicView`/`privateView` snapshots and animates from `GAME_EVENT`s. It must be able to
   rebuild the full screen from the latest snapshot alone.
8. **Register** in the app composition root (`apps/mobile/lib/app/providers.dart` → `gameRegistryProvider`,
   a `GameRegistry([...])` list) and add a `case` for the `gameId` in the `switch (game.gameId)` in
   `apps/mobile/lib/features/game/game_screen.dart`. The current code also has a `gameId != 'joker'` check
   in the same file, so review it when adding a game. No platform_core change is needed.
9. Run `tools/check_all.sh`.
