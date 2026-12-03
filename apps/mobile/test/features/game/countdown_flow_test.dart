import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partyplay/app/room/room_network.dart';
import 'package:partyplay/features/game/game_overlays.dart';
import 'package:partyplay/features/game/game_screen.dart';
import 'package:partyplay/features/result/result_screen.dart';
import 'package:protocol/protocol.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../screens/shot_helper.dart';
import 'room_fixture.dart';

/// Pumps real-I/O-driven state changes into the widget tree. Plain
/// `pumpAndSettle` would hang on animations and fake-zone timers.
Future<void> waitFor(WidgetTester tester, bool Function() cond) async {
  for (var i = 0; i < 300 && !cond(); i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
    await tester.pump();
  }
  expect(cond(), isTrue, reason: 'state did not change in time');
}

Widget inContainer(Device d, Widget w) =>
    UncontrolledProviderScope(container: d.container, child: screenApp(w));

void main() {
  group('countdown game screen', () {
    testWidgets('the current player taps a take and the counter moves',
        (tester) async {
      final net = MemoryRoomNetwork();
      final pair = await tester.runAsync(() => startCountdownRoom(net));
      final (host, guest) = pair!;
      addTearDown(() {
        host.container.dispose();
        guest.container.dispose();
      });

      final taker = currentTaker(host, guest);
      expect(taker, isNotNull, reason: 'someone must hold the first turn');
      final before = countdownCounter(taker!);
      final allowed = (taker.state.client.privateView!['allowedAmounts'] as List)
          .cast<num>()
          .map((n) => n.toInt())
          .toList();
      final amount = allowed.first;

      await tester.pumpWidget(inContainer(taker, const GameScreen()));
      await tester.pump();
      expect(find.byKey(Key('countdown-take-$amount')), findsOneWidget);

      await tester.tap(find.byKey(Key('countdown-take-$amount')));
      await waitFor(tester, () => countdownCounter(taker) != before);
      await tester.pump();
      expect(countdownCounter(taker), isNot(before));
      expect(find.byType(PauseOverlay), findsNothing);
    });

    testWidgets('a silent guest link pauses the game on the host',
        (tester) async {
      final net = MemoryRoomNetwork();
      final pair = await tester.runAsync(() => startCountdownRoom(net,
          hostTimings: pauseHostTimings, guestTimings: fastTimings));
      final (host, guest) = pair!;
      addTearDown(() {
        host.container.dispose();
        guest.container.dispose();
      });

      // The host's loopback client joins first; the guest's link is last.
      final transport = net.hosts.single;
      final guestPeer = transport.peers.last;
      transport.dropLink(guestPeer);

      await waitFor(tester, () => host.state.client.room?.pause != null);
      expect(host.state.client.room!.pause!.reason, 'player_disconnected');

      await tester.pumpWidget(inContainer(host, const GameScreen()));
      await tester.pump();
      expect(find.byType(PauseOverlay), findsOneWidget);
    });

    testWidgets('a finished countdown shows the ResultScreen', (tester) async {
      final net = MemoryRoomNetwork();
      final pair = await tester.runAsync(() => startCountdownRoom(net));
      final (host, guest) = pair!;
      addTearDown(() {
        host.container.dispose();
        guest.container.dispose();
      });

      // Play TAKEs with whichever device holds the turn until the game ends.
      // A stale-turn rejection is possible while state is in flight; the
      // loop simply retries, and the final expectation catches a stall.
      await tester.runAsync(() async {
        for (var i = 0;
            i < 200 && host.state.client.room?.phase != RoomPhase.result;
            i++) {
          final taker = currentTaker(host, guest);
          if (taker == null) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            continue;
          }
          await takeFirst(taker);
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
      });
      expect(host.state.client.room?.phase, RoomPhase.result);
      expect(host.state.client.room?.lastResult, isNotNull);

      await tester.pumpWidget(inContainer(host, const ResultScreen()));
      await tester.pump();
      expect(find.byType(ResultScreen), findsOneWidget);
      expect(find.byType(PpAvatar), findsWidgets);
    });
  });
}
