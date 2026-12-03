import 'joker_card.dart';
import 'joker_state.dart';

/// Throws [StateError] if [s] violates a Joker invariant.
///
/// Checked by GameSession in debug builds after every committed transition
/// and by the test suite after every simulated transition.
void checkJokerInvariants(JokerState s) {
  void fail(String message) => throw StateError('joker invariant: $message');

  // Cards: unique ids, exactly 53 in total, exactly one joker in play.
  final ids = <String>{};
  var total = 0;
  var jokers = 0;
  for (final seat in s.seats) {
    final ranks = <int>{};
    for (final JokerCard c in seat.hand) {
      if (!ids.add(c.cardId)) fail('duplicate cardId ${c.cardId}');
      total++;
      if (c.isJoker) {
        jokers++;
        continue;
      }
      // At most one card per non-joker rank in any hand between turns.
      if (!ranks.add(c.rank)) {
        fail('duplicate rank ${c.rank} in hand of ${seat.playerId}');
      }
    }
    if (seat.finished && seat.hand.isNotEmpty) {
      fail('finished player ${seat.playerId} still holds cards');
    }
  }
  for (final p in s.removedPairs) {
    if (p.first.isJoker || p.second.isJoker) fail('joker removed in a pair');
    if (p.first.rank != p.second.rank) fail('removed pair ranks differ');
    if (!ids.add(p.first.cardId) || !ids.add(p.second.cardId)) {
      fail('duplicate cardId in removed pair');
    }
    total += 2;
  }
  if (total != jokerDeckSize) fail('total cards $total != $jokerDeckSize');
  if (jokers != 1) fail('expected exactly one joker in hands, found $jokers');

  // Finish order must match finishRank of the finished seats.
  final finishedCount = s.seats.where((x) => x.finished).length;
  if (finishedCount != s.finishOrder.length) {
    fail('finishOrder length ${s.finishOrder.length} != finished $finishedCount');
  }
  for (var i = 0; i < s.finishOrder.length; i++) {
    final idx = s.indexOfPlayer(s.finishOrder[i]);
    if (idx < 0 || s.seats[idx].finishRank != i + 1) {
      fail('finishOrder[$i] inconsistent with finishRank');
    }
  }

  final unfinished = [for (final x in s.seats) if (!x.finished) x];
  if (s.finished) {
    if (unfinished.length != 1) fail('finished game with ${unfinished.length} unfinished');
    final loser = unfinished.single;
    if (s.loserId != loser.playerId) fail('loserId does not match remaining player');
    if (!loser.hand.any((c) => c.isJoker)) fail('loser does not hold the joker');
    if (s.drawerIndex != -1 || s.targetIndex != -1) fail('indices set after finish');
    if (s.handles.isNotEmpty || s.handleOrder.isNotEmpty) fail('handles after finish');
  } else {
    if (unfinished.length < 2) fail('running game with fewer than 2 unfinished players');
    if (s.turnNumber < 1) fail('running game without a started turn');
    if (s.acks.isNotEmpty) fail('acks before finish');
    final drawerIdx = s.drawerIndex;
    final targetIdx = s.targetIndex;
    if (drawerIdx < 0 || drawerIdx >= s.seats.length) fail('invalid drawerIndex');
    if (targetIdx < 0 || targetIdx >= s.seats.length) fail('invalid targetIndex');
    if (s.seats[drawerIdx].finished) fail('finished player is drawer');
    if (s.seats[targetIdx].finished) fail('finished player is target');
    if (targetIdx == drawerIdx) fail('drawer is target');

    final targetCardIds = {for (final c in s.seats[targetIdx].hand) c.cardId};
    if (s.handles.length != targetCardIds.length ||
        s.handleOrder.length != targetCardIds.length) {
      fail('handle count does not match target hand');
    }
    for (final h in s.handleOrder) {
      final cardId = s.handles[h];
      if (cardId == null || !targetCardIds.contains(cardId)) {
        fail('handle does not reference a card of the target');
      }
    }
  }
}
