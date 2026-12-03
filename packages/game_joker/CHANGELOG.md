# Changelog

## 1.0.0

- Joker (Old Maid) engine: 53-card deck with one joker, automatic pair removal,
  leftward turns, finish ranks, and loser holding the joker.
- Commands `DRAW_CARD`, `SHUFFLE_HAND`, `ACKNOWLEDGE_RESULT`; 900 ms draw input lock.
- Public and private views; events with private data merged per player.
- Invariant checks (`checkJokerInvariants`) run after every transition in tests.
- Bot simulation (`runJokerSimulations`) and `bin/simulate.dart`.
- Rules documented in `docs/game-rules/JOKER_RULES.md`.
