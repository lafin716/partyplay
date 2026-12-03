/// Pure-Dart view model parsed from the host's public and private Joker maps.
///
/// The parser only reads the wire shapes emitted by `game_joker` (publicView /
/// privateView). It never imports game rules: this package renders host data.
/// Opponents' ranks and suits are never part of these models for hidden cards;
/// only handles, counts and nicknames are exposed for other players.
library;

/// Thrown when a snapshot does not have the expected shape.
class JokerViewFormatException implements Exception {
  const JokerViewFormatException(this.message, [this.source]);

  final String message;

  final Object? source;

  @override
  String toString() => 'JokerViewFormatException: $message';
}

/// Which side of the table [to] sits on, seen from [from].
/// Seat i+1 is to the LEFT of seat i (game_core convention).
enum SeatSide { left, right, self }

/// One card face as the owner sees it. [rank] and [suit] are null for the joker.
class JokerFace {
  const JokerFace({this.rank, this.suit, this.isJoker = false});

  /// 1 (ace) .. 13 (king); null for the joker.
  final int? rank;

  /// spades | hearts | diamonds | clubs; null for the joker.
  final String? suit;
  final bool isJoker;

  factory JokerFace.fromMap(Map<String, dynamic> map) {
    final joker = map['joker'];
    final rank = map['rank'];
    final suit = map['suit'];
    if (joker is! bool) {
      throw const JokerViewFormatException('card.joker must be bool');
    }
    if (joker) return const JokerFace(isJoker: true);
    if (rank is! int || rank < 1 || rank > 13) {
      throw JokerViewFormatException('card.rank out of range: $rank');
    }
    if (suit is! String || !_suits.contains(suit)) {
      throw JokerViewFormatException('card.suit unknown: $suit');
    }
    return JokerFace(rank: rank, suit: suit);
  }

  /// Sort key for a hand: ranks ascending (ace first), joker last, then suit.
  int get sortKey => isJoker ? 1 << 20 : rank! * 4 + _suits.indexOf(suit!);

  static const List<String> _suits = ['spades', 'hearts', 'diamonds', 'clubs'];

  @override
  bool operator ==(Object other) =>
      other is JokerFace &&
      other.rank == rank &&
      other.suit == suit &&
      other.isJoker == isJoker;

  @override
  int get hashCode => Object.hash(rank, suit, isJoker);

  @override
  String toString() => isJoker ? 'JokerFace(joker)' : 'JokerFace($rank $suit)';
}

/// A seat as shown on the table (public information).
class JokerSeatView {
  const JokerSeatView({
    required this.playerId,
    required this.seatIndex,
    required this.nickname,
    required this.cardCount,
    required this.finished,
    this.finishRank,
  });

  final String playerId;
  final int seatIndex;
  final String nickname;

  /// Number of cards in hand. Only the count is public.
  final int cardCount;
  final bool finished;

  /// 1-based finishing place; null while still playing.
  final int? finishRank;

  factory JokerSeatView.fromMap(Map<String, dynamic> map) {
    final playerId = _str(map, 'playerId');
    final seatIndex = _int(map, 'seatIndex');
    final nickname = _str(map, 'nickname');
    final cardCount = _int(map, 'cardCount');
    final finished = map['finished'];
    if (finished is! bool) {
      throw const JokerViewFormatException('seat.finished must be bool');
    }
    final finishRank = map['finishRank'];
    if (finishRank != null && finishRank is! int) {
      throw const JokerViewFormatException('seat.finishRank must be int?');
    }
    if (cardCount < 0) {
      throw const JokerViewFormatException('seat.cardCount negative');
    }
    return JokerSeatView(
      playerId: playerId,
      seatIndex: seatIndex,
      nickname: nickname,
      cardCount: cardCount,
      finished: finished,
      finishRank: finishRank as int?,
    );
  }
}

/// A pair removed from a hand. Only the owner and the count are shown on the
/// table; ranks are not rendered for other players.
class JokerPairView {
  const JokerPairView({
    required this.playerId,
    required this.rank,
    required this.suits,
  });

  final String playerId;
  final int rank;
  final List<String> suits;

  factory JokerPairView.fromMap(Map<String, dynamic> map) {
    final suits = map['suits'];
    if (suits is! List || suits.length != 2) {
      throw const JokerViewFormatException('pair.suits must be a 2-item list');
    }
    return JokerPairView(
      playerId: _str(map, 'playerId'),
      rank: _int(map, 'rank'),
      suits: [for (final s in suits) s as String],
    );
  }
}

/// Public table state (`publicView` on the host).
class JokerPublicView {
  const JokerPublicView({
    required this.phase,
    required this.seats,
    required this.pairs,
    this.turnId,
    this.currentPlayerId,
    this.targetPlayerId,
    this.loserId,
    this.ranking = const [],
  });

  /// 'PLAYING' or 'FINISHED'.
  final String phase;
  final String? turnId;
  final String? currentPlayerId;
  final String? targetPlayerId;

  /// Sorted by seatIndex (physical circular order).
  final List<JokerSeatView> seats;
  final List<JokerPairView> pairs;
  final String? loserId;
  final List<String> ranking;

  bool get isFinished => phase == 'FINISHED';

  JokerSeatView? seatOf(String playerId) {
    for (final s in seats) {
      if (s.playerId == playerId) return s;
    }
    return null;
  }

  int pairCountOf(String playerId) =>
      pairs.where((p) => p.playerId == playerId).length;

  factory JokerPublicView.fromMap(Map<String, dynamic> map) {
    final phase = _str(map, 'phase');
    final players = map['players'];
    if (players is! List) {
      throw const JokerViewFormatException('players must be a list');
    }
    final seats = [
      for (final p in players)
        JokerSeatView.fromMap(_asMap(p, 'players[]')),
    ]..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
    final pairsRaw = map['removedPairs'];
    final pairs = pairsRaw is List
        ? [for (final p in pairsRaw) JokerPairView.fromMap(_asMap(p, 'pair'))]
        : const <JokerPairView>[];
    final rankingRaw = map['ranking'];
    return JokerPublicView(
      phase: phase,
      seats: List.unmodifiable(seats),
      pairs: List.unmodifiable(pairs),
      turnId: map['turnId'] as String?,
      currentPlayerId: map['currentPlayerId'] as String?,
      targetPlayerId: map['targetPlayerId'] as String?,
      loserId: map['loserId'] as String?,
      ranking: rankingRaw is List ? [for (final r in rankingRaw) r as String] : const [],
    );
  }
}

/// A player's own view (`privateView` on the host).
class JokerPrivateView {
  const JokerPrivateView({
    required this.playerId,
    required this.hand,
    required this.isCurrentDrawer,
    required this.targetHandles,
  });

  final String playerId;

  /// Own cards, in the order the host sent them. Use [sortedHand] to render.
  final List<JokerFace> hand;
  final bool isCurrentDrawer;

  /// Opaque handles for the target's cards. Only non-empty for the drawer.
  /// Their order is random and reveals nothing about the cards.
  final List<String> targetHandles;

  List<JokerFace> get sortedHand {
    final copy = [...hand]..sort((a, b) => a.sortKey.compareTo(b.sortKey));
    return List.unmodifiable(copy);
  }

  factory JokerPrivateView.fromMap(Map<String, dynamic> map) {
    final hand = map['hand'];
    if (hand is! List) {
      throw const JokerViewFormatException('hand must be a list');
    }
    final drawer = map['isCurrentDrawer'];
    if (drawer is! bool) {
      throw const JokerViewFormatException('isCurrentDrawer must be bool');
    }
    final handles = map['targetHandles'];
    final targetHandles = handles is List
        ? [for (final h in handles) h as String]
        : const <String>[];
    if (!drawer && targetHandles.isNotEmpty) {
      throw const JokerViewFormatException(
          'targetHandles present for a non-drawer');
    }
    return JokerPrivateView(
      playerId: _str(map, 'playerId'),
      hand: List.unmodifiable([
        for (final c in hand) JokerFace.fromMap(_asMap(c, 'hand[]')),
      ]),
      isCurrentDrawer: drawer,
      targetHandles: List.unmodifiable(targetHandles),
    );
  }
}

/// Seat relation from [from] to [to]. [seats] must be sorted by seatIndex.
/// Seat i+1 is to the LEFT of seat i, so a target within the next n/2 seats
/// going forward (circularly) is on the drawer's left.
SeatSide seatSideOf(List<JokerSeatView> seats, String from, String to) {
  if (from == to) return SeatSide.self;
  final n = seats.length;
  final a = seats.indexWhere((s) => s.playerId == from);
  final b = seats.indexWhere((s) => s.playerId == to);
  if (a < 0 || b < 0) return SeatSide.right;
  final diff = (b - a + n) % n;
  return diff >= 1 && diff <= n ~/ 2 ? SeatSide.left : SeatSide.right;
}

Map<String, dynamic> _asMap(Object? v, String what) {
  if (v is Map<String, dynamic>) return v;
  if (v is Map) return Map<String, dynamic>.from(v);
  throw JokerViewFormatException('$what must be an object');
}

String _str(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is! String) throw JokerViewFormatException('$key must be a string');
  return v;
}

int _int(Map<String, dynamic> map, String key) {
  final v = map[key];
  if (v is! int) throw JokerViewFormatException('$key must be an int');
  return v;
}
