import 'package:game_core/game_core.dart';

import 'joker_card.dart';
import 'joker_pairs.dart';
import 'joker_rules.dart';

/// One seat. Immutable; the engine replaces seats with [copyWith].
class JokerSeat {
  const JokerSeat({
    required this.playerId,
    required this.seatIndex,
    required this.nickname,
    required this.hand,
    this.finishRank,
  });

  final String playerId;
  final int seatIndex;
  final String nickname;

  /// Cards in display order (secret).
  final List<JokerCard> hand;

  /// 1-based finishing place, null while the player still holds cards.
  final int? finishRank;

  bool get finished => finishRank != null;

  JokerSeat copyWith({List<JokerCard>? hand, int? finishRank}) => JokerSeat(
        playerId: playerId,
        seatIndex: seatIndex,
        nickname: nickname,
        hand: hand ?? this.hand,
        finishRank: finishRank ?? this.finishRank,
      );

  /// Public entry of `publicView().players`. No card faces.
  Map<String, dynamic> publicJson() => {
        'playerId': playerId,
        'seatIndex': seatIndex,
        'nickname': nickname,
        'cardCount': hand.length,
        'finished': finished,
        'finishRank': finishRank,
      };
}

/// Engine state of one Joker game. Immutable after construction.
///
/// [seats] is in circular seat order: position i+1 sits to the LEFT of
/// position i. Turn rotation uses list positions, not [JokerSeat.seatIndex].
class JokerState extends GameState {
  const JokerState({
    required this.rules,
    required this.seats,
    required this.removedPairs,
    required this.finishOrder,
    required this.turnNumber,
    required this.drawerIndex,
    required this.targetIndex,
    required this.handles,
    required this.handleOrder,
    required this.acks,
    required this.loserId,
    required this.lastAction,
  });

  final JokerRules rules;
  final List<JokerSeat> seats;

  /// Pairs already discarded (cards not in any hand).
  final List<RemovedPair> removedPairs;

  /// Player ids in finishing order (1st first), excluding the loser.
  final List<String> finishOrder;

  /// Number of turns started so far (0 if the game ended during the deal).
  final int turnNumber;

  /// Position in [seats] of the current drawer, -1 when game is over.
  final int drawerIndex;

  /// Position in [seats] of the current target, -1 when game is over.
  final int targetIndex;

  /// Secret: opaque handle -> cardId of the target's cards for this turn.
  final Map<String, String> handles;

  /// Handles in the order shown to the drawer.
  final List<String> handleOrder;

  /// Player ids that acknowledged the result (sorted).
  final List<String> acks;

  /// Non-null once the game is finished.
  final String? loserId;

  /// Public description of the last committed action.
  final Map<String, dynamic>? lastAction;

  bool get finished => loserId != null;

  /// Changes every turn; null once finished.
  String? get turnId => finished ? null : 't$turnNumber';

  String? get currentPlayerId =>
      drawerIndex < 0 ? null : seats[drawerIndex].playerId;

  String? get targetPlayerId =>
      targetIndex < 0 ? null : seats[targetIndex].playerId;

  int indexOfPlayer(String playerId) =>
      seats.indexWhere((s) => s.playerId == playerId);

  JokerState copyWith({
    List<JokerSeat>? seats,
    List<RemovedPair>? removedPairs,
    List<String>? finishOrder,
    int? turnNumber,
    int? drawerIndex,
    int? targetIndex,
    Map<String, String>? handles,
    List<String>? handleOrder,
    List<String>? acks,
    String? loserId,
    Map<String, dynamic>? lastAction,
  }) =>
      JokerState(
        rules: rules,
        seats: seats ?? this.seats,
        removedPairs: removedPairs ?? this.removedPairs,
        finishOrder: finishOrder ?? this.finishOrder,
        turnNumber: turnNumber ?? this.turnNumber,
        drawerIndex: drawerIndex ?? this.drawerIndex,
        targetIndex: targetIndex ?? this.targetIndex,
        handles: handles ?? this.handles,
        handleOrder: handleOrder ?? this.handleOrder,
        acks: acks ?? this.acks,
        loserId: loserId ?? this.loserId,
        lastAction: lastAction ?? this.lastAction,
      );

  @override
  Map<String, dynamic> toJson() => {
        // Debug only: contains secrets.
        'turnId': turnId,
        'drawerIndex': drawerIndex,
        'targetIndex': targetIndex,
        'finishOrder': finishOrder,
        'loserId': loserId,
        'seats': [
          for (final s in seats)
            {
              ...s.publicJson(),
              'hand': [for (final c in s.hand) c.toJson()],
            },
        ],
        'removedPairs': [
          for (final p in removedPairs)
            {
              'playerId': p.ownerId,
              'cards': [p.first.toJson(), p.second.toJson()],
            },
        ],
      };
}
