import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_joker_ui/game_joker_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'fixtures.dart';

const _strings = JokerStrings();

Widget _host({
  required Widget child,
  Size size = const Size(412, 915),
  double textScale = 1.0,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: TextScaler.linear(textScale),
      disableAnimations: true,
    ),
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: SafeArea(child: child)),
    ),
  );
}

JokerTable _table({
  Map<String, dynamic>? pub,
  Map<String, dynamic>? priv,
  String me = 'p0',
  List<JokerUiEvent> events = const [],
  bool renderSnapshotOnly = false,
  bool inputLocked = false,
  void Function(String)? onDraw,
  VoidCallback? onShuffle,
  VoidCallback? onAcknowledge,
  void Function(JokerUiEvent)? onEventPlayed,
  FeedbackService? feedback,
}) {
  return JokerTable(
    publicState: pub ?? publicMap(),
    privateView: priv ?? privateMap(me: me),
    myPlayerId: me,
    events: events,
    renderSnapshotOnly: renderSnapshotOnly,
    inputLocked: inputLocked,
    onDraw: onDraw,
    onShuffle: onShuffle,
    onAcknowledge: onAcknowledge,
    onEventPlayed: onEventPlayed,
    feedback: feedback,
    strings: _strings,
  );
}

Future<void> _pump(WidgetTester tester, Widget w,
    {Size size = const Size(412, 915), double textScale = 1.0}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_host(child: w, size: size, textScale: textScale));
  await tester.pump();
}

void main() {
  group('perspectives', () {
    testWidgets('drawer taps a back once to select, second tap draws it',
        (tester) async {
      final drawn = <String>[];
      await _pump(
        tester,
        _table(
          me: 'p0',
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(me: 'p0', drawer: true, handles: ['h1', 'h2', 'h3']),
          onDraw: drawn.add,
        ),
      );
      expect(find.text(_strings.drawerHint), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('back-h2')));
      await tester.pump();
      expect(drawn, isEmpty, reason: 'first tap only selects');
      expect(find.text(_strings.selectHint), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('back-h2')));
      await tester.pump();
      expect(drawn, ['h2']);
    });

    testWidgets('drawer can draw with the draw button after selecting',
        (tester) async {
      final drawn = <String>[];
      await _pump(
        tester,
        _table(
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(drawer: true, handles: ['h1', 'h2']),
          onDraw: drawn.add,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('back-h1')));
      await tester.pump();
      await tester.tap(find.text(_strings.draw));
      await tester.pump();
      expect(drawn, ['h1']);
    });

    testWidgets('target sees the target hint and no draw controls',
        (tester) async {
      await _pump(
        tester,
        _table(
          me: 'p1',
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(me: 'p1'),
          onDraw: (_) => fail('target must not draw'),
        ),
      );
      expect(find.text(_strings.targetHint), findsOneWidget);
      expect(find.byKey(const ValueKey('back-h1')), findsNothing);
      expect(find.text(_strings.draw), findsNothing);
    });

    testWidgets('spectator sees waiting hint and counts, not handles',
        (tester) async {
      await _pump(
        tester,
        _table(
          me: 'p2',
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(me: 'p2'),
        ),
      );
      expect(find.text(_strings.waitingHint), findsOneWidget);
      expect(find.text(_strings.cardCount(5)), findsWidgets);
      expect(find.byKey(const ValueKey('back-h1')), findsNothing);
    });

    testWidgets('my turn shows the banner label and turn arrow',
        (tester) async {
      await _pump(
        tester,
        _table(
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(drawer: true, handles: ['h1']),
        ),
      );
      expect(find.text(_strings.myTurn), findsOneWidget);
      expect(find.text(_strings.turnArrow(_strings.me, 'Player1')),
          findsOneWidget);
    });

    testWidgets('not my turn: no my-turn label, arrow shows both names',
        (tester) async {
      await _pump(
        tester,
        _table(
          me: 'p2',
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(me: 'p2'),
        ),
      );
      expect(find.text(_strings.myTurn), findsNothing);
      expect(find.text(_strings.turnArrow('Player0', 'Player1')),
          findsOneWidget);
    });

    testWidgets('finished game shows ranking and loser', (tester) async {
      await _pump(
        tester,
        _table(
          pub: publicMap(
            phase: 'FINISHED',
            loser: 'p2',
            ranking: ['p0', 'p1', 'p2'],
            current: null,
            target: null,
          ),
          priv: privateMap(),
          onAcknowledge: () {},
        ),
      );
      expect(find.text(_strings.finishedTitle), findsOneWidget);
      expect(find.text(_strings.loserLabel('Player2')), findsOneWidget);
      expect(find.text(_strings.acknowledge), findsOneWidget);
    });

    testWidgets('shuffle button calls onShuffle and is locked by inputLocked',
        (tester) async {
      var shuffled = 0;
      await _pump(
        tester,
        _table(
          priv: privateMap(),
          pub: publicMap(current: 'p1', target: 'p2'),
          onShuffle: () => shuffled++,
        ),
      );
      await tester.tap(find.text(_strings.shuffle));
      await tester.pump();
      expect(shuffled, 1);

      await _pump(
        tester,
        _table(
          priv: privateMap(),
          pub: publicMap(current: 'p1', target: 'p2'),
          onShuffle: () => shuffled++,
          inputLocked: true,
        ),
      );
      expect(find.text(_strings.inputLockedHint), findsOneWidget);
      await tester.tap(find.text(_strings.shuffle));
      await tester.pump();
      expect(shuffled, 1, reason: 'locked input must not call onShuffle');
    });
  });

  group('eventId dedupe and animation', () {
    testWidgets('the same eventId plays once even when repeated',
        (tester) async {
      final played = <String>[];
      final fb = RecordingFeedback();
      final e1 = turnStarted('s-1', current: 'p0');
      await _pump(tester, _table(onEventPlayed: (e) => played.add(e.eventId), feedback: fb));
      await _pump(tester, _table(events: [e1], onEventPlayed: (e) => played.add(e.eventId), feedback: fb));
      await _pump(tester, _table(events: [e1], onEventPlayed: (e) => played.add(e.eventId), feedback: fb));
      await _pump(tester, _table(events: [e1, e1], onEventPlayed: (e) => played.add(e.eventId), feedback: fb));
      expect(played, ['s-1']);
      expect(fb.haptics, [Haptic.heavy], reason: 'my turn haptic fires once');
    });

    testWidgets('a new eventId after a repeat plays exactly once more',
        (tester) async {
      final played = <String>[];
      final fb = RecordingFeedback();
      await _pump(tester, _table(feedback: fb, onEventPlayed: (e) => played.add(e.eventId)));
      final e1 = turnStarted('s-1', current: 'p0');
      final e2 = turnStarted('s-2', current: 'p0');
      await _pump(tester, _table(events: [e1], feedback: fb, onEventPlayed: (e) => played.add(e.eventId)));
      await _pump(tester, _table(events: [e1, e2], feedback: fb, onEventPlayed: (e) => played.add(e.eventId)));
      expect(played, ['s-1', 's-2']);
    });

    testWidgets('a turn that is not mine plays no heavy haptic', (tester) async {
      final fb = RecordingFeedback();
      await _pump(tester, _table(feedback: fb));
      await _pump(tester,
          _table(feedback: fb, events: [turnStarted('s-9', current: 'p2')]));
      expect(fb.haptics.where((h) => h == Haptic.heavy), isEmpty);
    });
  });

  group('snapshot-only rendering', () {
    testWidgets('events present at mount are history and do not animate',
        (tester) async {
      final played = <String>[];
      await _pump(
        tester,
        _table(
          events: [turnStarted('s-1', current: 'p0')],
          onEventPlayed: (e) => played.add(e.eventId),
        ),
      );
      expect(played, isEmpty);
    });

    testWidgets('renderSnapshotOnly claims new events without playing them',
        (tester) async {
      final played = <String>[];
      final fb = RecordingFeedback();
      await _pump(tester, _table(feedback: fb, onEventPlayed: (e) => played.add(e.eventId)));
      await _pump(
        tester,
        _table(
          feedback: fb,
          renderSnapshotOnly: true,
          events: [turnStarted('s-5', current: 'p0')],
          onEventPlayed: (e) => played.add(e.eventId),
        ),
      );
      expect(played, isEmpty);
      expect(fb.haptics, isEmpty);

      // Once snapshot-only ends, the same event must not replay.
      await _pump(
        tester,
        _table(
          feedback: fb,
          events: [turnStarted('s-5', current: 'p0')],
          onEventPlayed: (e) => played.add(e.eventId),
        ),
      );
      expect(played, isEmpty);
    });

    testWidgets('unknown event type renders snapshot only, no sound or haptic',
        (tester) async {
      final fb = RecordingFeedback();
      await _pump(tester, _table(feedback: fb));
      await _pump(
        tester,
        _table(
          feedback: fb,
          events: [
            const JokerUiEvent(eventId: 's-7', type: 'SOMETHING_NEW'),
          ],
        ),
      );
      expect(fb.sounds, isEmpty);
      expect(fb.haptics, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('snapshot changes render without any event', (tester) async {
      await _pump(tester, _table(pub: publicMap(current: 'p0', target: 'p1')));
      expect(find.text(_strings.turnArrow(_strings.me, 'Player1')),
          findsOneWidget);
      await _pump(
        tester,
        _table(
          me: 'p0',
          pub: publicMap(current: 'p2', target: 'p0'),
          priv: privateMap(me: 'p0'),
        ),
      );
      expect(find.text(_strings.turnArrow('Player2', _strings.me)),
          findsOneWidget);
    });

    testWidgets('malformed public state shows the loading hint, not a crash',
        (tester) async {
      await _pump(
        tester,
        JokerTable(
          publicState: const {'phase': 'PLAYING'},
          myPlayerId: 'p0',
          strings: _strings,
        ),
      );
      expect(find.text(_strings.loadingHint), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('privacy', () {
    testWidgets('opponents never show rank or suit text', (tester) async {
      await _pump(
        tester,
        _table(
          me: 'p0',
          pub: publicMap(
            n: 3,
            pairs: [
              {'playerId': 'p1', 'rank': 13, 'suits': ['S', 'H']},
            ],
          ),
          priv: privateMap(
            me: 'p0',
            hand: [
              {'rank': 2, 'suit': 'clubs', 'joker': false},
            ],
          ),
        ),
      );
      // The removed pair was K; it must not appear anywhere.
      expect(find.text('K'), findsNothing);
      expect(find.text(_strings.pairCount(1)), findsOneWidget);
    });
  });

  group('layout', () {
    const sizes = [Size(320, 568), Size(412, 915)];
    const scales = [1.0, 1.5];
    const playerCounts = [2, 4, 8];

    for (final size in sizes) {
      for (final scale in scales) {
        for (final n in playerCounts) {
          testWidgets(
              'no overflow at ${size.width.toInt()}x${size.height.toInt()} '
              'text $scale with $n players', (tester) async {
            await _pump(
              tester,
              _table(
                pub: publicMap(
                  n: n,
                  current: 'p0',
                  target: 'p1',
                  nickname: (i) => 'LongNicknameNumber$i',
                  pairs: [
                    for (var i = 0; i < n; i++)
                      {'playerId': 'p$i', 'rank': 5, 'suits': ['C', 'D']},
                  ],
                ),
                priv: privateMap(
                  drawer: true,
                  handles: [for (var i = 0; i < 12; i++) 'h$i'],
                ),
              ),
              size: size,
              textScale: scale,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }

    testWidgets('finished panel with 8 players does not overflow at 1.5x',
        (tester) async {
      await _pump(
        tester,
        _table(
          pub: publicMap(
            n: 8,
            phase: 'FINISHED',
            loser: 'p7',
            ranking: [for (var i = 0; i < 8; i++) 'p$i'],
            current: null,
            target: null,
          ),
          priv: privateMap(),
          onAcknowledge: () {},
        ),
        size: const Size(320, 568),
        textScale: 1.5,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('back cards and action buttons meet the 48dp touch target',
        (tester) async {
      await _pump(
        tester,
        _table(
          pub: publicMap(current: 'p0', target: 'p1'),
          priv: privateMap(drawer: true, handles: ['h1']),
          onShuffle: () {},
        ),
        size: const Size(320, 568),
      );
      final back = tester.getSize(find.byKey(const ValueKey('back-h1')));
      expect(back.width, greaterThanOrEqualTo(48));
      expect(back.height, greaterThanOrEqualTo(48));

      final shuffle = tester.getSize(find.ancestor(
        of: find.text(_strings.shuffle),
        matching: find.byType(PpButton),
      ));
      expect(shuffle.height, greaterThanOrEqualTo(48));
    });
  });
}
