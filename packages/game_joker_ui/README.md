# game_joker_ui

Flutter widgets for the Joker (Old Maid) table: seats, the drawer's face-down
target cards, the hand, turn banner, and card animations keyed by `eventId`.

This package is pure rendering. It has no networking, no game rules, and no
transport imports. The host supplies:

- the public state (`publicView` from `game_joker`),
- the viewer's own private state (`privateView`, only the owner's cards and handles),
- the `GAME_EVENT` stream (`eventId`, `type`, `data`, with `data.private` merged only for the entitled player).

## Status

### Implemented
- `JokerTable` widget (`lib/src/widgets/joker_table.dart`) with per-perspective UI:
  drawer (tap a back to select, second tap or the Draw button draws), target,
  spectator, my turn, and finished.
- Pure-Dart view model (`lib/src/model/joker_view.dart`): `JokerPublicView`,
  `JokerPrivateView`, `JokerFace`, `JokerSeatView`, `JokerPairView`, `seatSideOf`.
- `JokerUiEvent.fromWire` splits `data.private` from the public data.
- `JokerEventDeduper`: each `eventId` plays at most once (bounded memory, oldest evicted).
- Snapshot-only rendering: events present at mount, or delivered while
  `renderSnapshotOnly` is set, are claimed without animation. Unknown event types
  render the snapshot only.
- Animations (`lib/src/widgets/joker_flight.dart`) run as overlays and never block state.
- Feedback through `ui_kit` `FeedbackService` (passed directly or via `PpFeedbackScope`).
- Korean default strings in `JokerStrings`; English via `JokerStrings.en()`.
- Privacy: opponents' pair ranks and suits are never rendered. Pair removal shows a
  generic chip and a count only.
- Layout: `SingleChildScrollView` plus `Wrap`, so no overflow at 320x568 and 412x915,
  text scale 1.0 and 1.5, and 2 to 8 players. Card backs and action buttons meet the
  48 dp minimum touch target.

### Planned
- Screenshot harness under `test/screens/` for the UI review (T16).
- Card art (faces and backs) from the `codex-image` route, if the leader requests it.

### Unverified
- Device haptics and audio output (needs a real phone).
- Real-device rendering and typography beyond the widget test matrix.
- The real `eventId` stream from the app adapter (T08/T09). The tests use synthetic events.
- Animation timing feel on device.

## Public API

```dart
import 'package:game_joker_ui/game_joker_ui.dart';

JokerTable(
  publicState: publicView,          // Map from the host
  privateView: privateView,         // Map? (null until the first private snapshot)
  myPlayerId: myId,
  events: events,                   // List<JokerUiEvent>, eventId-keyed
  renderSnapshotOnly: false,        // true after a resume or gap: render without animating
  avatarIds: avatarIds,             // Map<String, int>
  strings: const JokerStrings(),    // or JokerStrings.en()
  feedback: null,                   // falls back to PpFeedbackScope.maybeOf(context)
  inputLocked: false,               // host INPUT_LOCK: disables draw, shuffle, acknowledge
  onDraw: (handle) {},
  onShuffle: () {},                 // null hides the shuffle action
  onAcknowledge: () {},             // shown when the game is finished
  onEventPlayed: (event) {},        // optional hook, called once per played event
);
```

Dependencies: `flutter`, `ui_kit` (path `../ui_kit`). No dependency on `game_joker`
or `platform_core`: the widget consumes plain maps, so the app adapter does the wiring.

## Testing

```bash
cd packages/game_joker_ui
flutter analyze
flutter test
```

Test files:
- `test/joker_view_test.dart`: parser, `seatSideOf`, `JokerFace`.
- `test/event_test.dart`: `fromWire` private split, deduper claim and eviction.
- `test/joker_table_test.dart`: perspectives, eventId dedupe, snapshot-only
  rendering, privacy, and the layout matrix (320x568 and 412x915 x text 1.0 and 1.5 x
  2, 4, 8 players, plus a finished 8-player case at 1.5x) and 48 dp targets.
- `test/fixtures.dart`: shared maps and a recording `FeedbackService` double.

## Conventions

- Handles are opaque. The UI never derives card identity from handle order.
- Seat i+1 sits to the left of seat i (`seatSideOf`).
- Snapshots are truth. Animations are cosmetic.
