# game_dummy

Countdown ("숫자 피하기") test game. It proves that a game module can be added to
PartyPlay through `game_core` without touching `platform_core`.

Pure Dart. Depends only on `game_core`.

- Rules: `docs/game-rules/DUMMY_RULES.md`
- Tests: `dart test`
- Simulations: `dart run bin/simulate.dart --games 500 --seed 1 [--no-noise]`
