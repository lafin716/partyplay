# game_joker

Joker (Old Maid) rules engine for PartyPlay. Pure Dart, depends only on `game_core`.
No Flutter, platform, or transport imports.

- Rules and engine contract: `docs/game-rules/JOKER_RULES.md`
- Entry point: `JokerGameModule` / `jokerDefinition` (`lib/game_joker.dart`)
- Tests: `dart test` (unit tests plus a 10,000-game simulation)
- Simulation CLI: `dart run bin/simulate.dart --games 10000 --seed 1 [--no-noise]`

Turns: the drawer takes one card from the nearest unfinished seat to the left. Commands:
`DRAW_CARD`, `SHUFFLE_HAND`, `ACKNOWLEDGE_RESULT`. Events and views are listed in the rules doc.
