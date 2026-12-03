import 'package:flutter_test/flutter_test.dart';
import 'package:game_joker_ui/game_joker_ui.dart';

import 'fixtures.dart';

void main() {
  group('JokerPublicView.fromMap', () {
    test('parses seats sorted by seatIndex with counts and pairs', () {
      final raw = publicMap(n: 4, pairs: [
        {'playerId': 'p2', 'rank': 5, 'suits': ['C', 'D']},
      ]);
      raw['players'] = (raw['players'] as List).reversed.toList();
      final v = JokerPublicView.fromMap(raw);
      expect([for (final s in v.seats) s.seatIndex], [0, 1, 2, 3]);
      expect(v.pairCountOf('p2'), 1);
      expect(v.pairCountOf('p0'), 0);
      expect(v.isFinished, isFalse);
      expect(v.seatOf('p3')?.nickname, 'Player3');
      expect(v.seatOf('missing'), isNull);
    });

    test('finished phase exposes ranking and loser', () {
      final v = JokerPublicView.fromMap(publicMap(
        phase: 'FINISHED',
        loser: 'p2',
        ranking: ['p0', 'p1', 'p2'],
      ));
      expect(v.isFinished, isTrue);
      expect(v.loserId, 'p2');
      expect(v.ranking, ['p0', 'p1', 'p2']);
    });

    test('missing players list is a format error', () {
      final raw = publicMap()..remove('players');
      expect(
        () => JokerPublicView.fromMap(raw),
        throwsA(isA<JokerViewFormatException>()),
      );
    });

    test('non-map seat entry is a format error', () {
      final raw = publicMap();
      raw['players'] = ['not a map'];
      expect(
        () => JokerPublicView.fromMap(raw),
        throwsA(isA<JokerViewFormatException>()),
      );
    });
  });

  group('JokerPrivateView.fromMap', () {
    test('drawer receives handles; sortedHand puts jokers last', () {
      final v = JokerPrivateView.fromMap(
          privateMap(drawer: true, handles: ['h1', 'h2']));
      expect(v.isCurrentDrawer, isTrue);
      expect(v.targetHandles, ['h1', 'h2']);
      final sorted = v.sortedHand;
      expect(sorted.last.isJoker, isTrue);
      expect(sorted.first.rank, 2);
      expect(sorted.length, 3);
    });

    test('non-drawer with handles is rejected (no leak of handle data)', () {
      final raw = privateMap(drawer: false)..['targetHandles'] = ['h1'];
      expect(
        () => JokerPrivateView.fromMap(raw),
        throwsA(isA<JokerViewFormatException>()),
      );
    });

    test('isCurrentDrawer must be a bool', () {
      final raw = privateMap()..['isCurrentDrawer'] = 'yes';
      expect(
        () => JokerPrivateView.fromMap(raw),
        throwsA(isA<JokerViewFormatException>()),
      );
    });
  });

  group('seatSideOf', () {
    final seats = JokerPublicView.fromMap(publicMap(n: 4)).seats;

    test('the next seat to the left of me is on the left', () {
      expect(seatSideOf(seats, 'p0', 'p1'), SeatSide.left);
      expect(seatSideOf(seats, 'p0', 'p2'), SeatSide.left);
    });

    test('seats past the halfway point wrap to the right', () {
      expect(seatSideOf(seats, 'p0', 'p3'), SeatSide.right);
    });

    test('circular wrap works from the last seat', () {
      expect(seatSideOf(seats, 'p3', 'p0'), SeatSide.left);
    });
  });

  group('JokerFace', () {
    test('joker has no rank or suit', () {
      final f = JokerFace.fromMap({'rank': null, 'suit': null, 'joker': true});
      expect(f.isJoker, isTrue);
      expect(f.rank, isNull);
      expect(f.suit, isNull);
    });
  });
}
