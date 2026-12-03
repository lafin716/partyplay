import 'package:game_core/game_core.dart';
import 'package:game_joker/game_joker.dart';
import 'package:test/test.dart';

import 'support/joker_fixtures.dart';

void main() {
  final engine = JokerEngine();

  test('handle order is not the target hand order for some seed', () {
    var differs = 0;
    for (var seed = 1; seed <= 40; seed++) {
      final s = engine
          .init(GameSetup(sessionId: 'h$seed', players: players(4)),
              testContext(seed))
          .state as JokerState;
      final target = s.seats[s.targetIndex].hand.map((c) => c.cardId).toList();
      final ordered = [for (final h in s.handleOrder) s.handles[h]!];
      if (ordered.join(',') != target.join(',')) differs++;
    }
    expect(differs, greaterThan(0));
  });

  test('a card taken by the drawer does not always get the last handle slot',
      () {
    // Two players. Turn 1: A draws card X from B. Turn 2: B draws from A, and
    // A's hand (which ends with X) is the handle list. Record X's slot.
    final slotsByLength = <int, List<int>>{};
    for (var seed = 1; seed <= 4000; seed++) {
      final s1 = engine
          .init(GameSetup(sessionId: 'd$seed', players: players(2)),
              testContext(seed))
          .state as JokerState;
      final a = s1.drawerIndex;
      final handle = s1.handleOrder.first;
      final taken = s1.handles[handle]!;
      final s2 = engine
          .apply(
            s1,
            GameCommand(
              commandId: 'c1',
              playerId: s1.currentPlayerId!,
              type: 'DRAW_CARD',
              turnId: s1.turnId,
              data: {'handle': handle},
            ),
            testContext(seed),
          )
          .state as JokerState;
      if (s2.finished) continue;
      // Turn 2 target must be A, and X must still be in A's hand (not paired).
      if (s2.targetIndex != a) continue;
      final hand = s2.seats[a].hand;
      if (!hand.any((c) => c.cardId == taken)) continue;

      final xHandle = s2.handles.keys.singleWhere((h) => s2.handles[h] == taken);
      final slot = s2.handleOrder.indexOf(xHandle);
      expect(slot, inInclusiveRange(0, hand.length - 1));
      slotsByLength.putIfAbsent(hand.length, () => []).add(slot);
    }

    // Hands of length 1 have only one slot, so they are excluded from the
    // "not always last" check. Lengths with enough samples are checked.
    final lengths = slotsByLength.entries
        .where((e) => e.key >= 2 && e.value.length >= 30)
        .toList();
    expect(lengths, isNotEmpty, reason: 'not enough samples');
    for (final e in lengths) {
      final len = e.key;
      final slots = e.value;
      // Every slot is hit at least once: no fixed position.
      expect(slots.toSet(), {for (var i = 0; i < len; i++) i},
          reason: 'hand length $len: slots ${slots.toSet()}');
      // The last slot is not the deterministic answer.
      final lastCount = slots.where((i) => i == len - 1).length;
      expect(lastCount, lessThan(slots.length),
          reason: 'hand length $len: always last');
    }
  });
}
