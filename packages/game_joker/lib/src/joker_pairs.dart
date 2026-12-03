import 'joker_card.dart';

/// Two cards of equal rank that were removed from one player's hand.
/// The joker is never part of a pair.
class RemovedPair {
  const RemovedPair({
    required this.ownerId,
    required this.first,
    required this.second,
  });

  final String ownerId;
  final JokerCard first;
  final JokerCard second;

  /// Public payload: rank and suits are revealed, card ids are not.
  Map<String, dynamic> toPublicJson() => {
        'playerId': ownerId,
        'rank': first.rank,
        'suits': [first.suit!.name, second.suit!.name],
      };
}

/// Result of [splitPairs].
class PairSplit {
  const PairSplit(this.remaining, this.pairs);

  /// Cards still held, in original order.
  final List<JokerCard> remaining;
  final List<RemovedPair> pairs;
}

/// Removes every same-rank pair from [hand].
///
/// Two cards of one rank form a pair. With three of a rank one card stays;
/// with four, two pairs are removed. Jokers never pair. The relative order of
/// the remaining cards is preserved.
PairSplit splitPairs(String ownerId, List<JokerCard> hand) {
  final waitingByRank = <int, JokerCard>{};
  final removedIds = <String>{};
  final pairs = <RemovedPair>[];
  for (final card in hand) {
    if (card.isJoker) continue;
    final waiting = waitingByRank.remove(card.rank);
    if (waiting == null) {
      waitingByRank[card.rank] = card;
    } else {
      removedIds.add(waiting.cardId);
      removedIds.add(card.cardId);
      pairs.add(RemovedPair(ownerId: ownerId, first: waiting, second: card));
    }
  }
  return PairSplit(
    [for (final card in hand) if (!removedIds.contains(card.cardId)) card],
    pairs,
  );
}
