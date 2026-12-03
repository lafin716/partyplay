# Changelog

## 0.1.0 (unreleased)

- Initial Joker table UI package (T10).
- `JokerTable` widget with drawer, target, spectator, my-turn, and finished perspectives.
- Pure-Dart view model: `JokerPublicView`, `JokerPrivateView`, `JokerFace`,
  `JokerSeatView`, `JokerPairView`, `seatSideOf`.
- `JokerUiEvent.fromWire` and `JokerEventDeduper` (eventId dedupe, bounded memory).
- Snapshot-only rendering for mount, resume, and unknown event types.
- Card flight, slide-out, and pair-fade animations as non-blocking overlays.
- `JokerStrings` with Korean defaults and an English set.
- Widget and unit tests: 46 tests, including the layout matrix and privacy checks.
