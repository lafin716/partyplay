import 'package:game_core/game_core.dart';
import 'package:game_joker/game_joker.dart';

GameContext testContext([int seed = 1]) =>
    GameContext(random: SeededRandomSource(seed), nowMs: 0);

JokerCard card(String cardId, int rank, [JokerSuit suit = JokerSuit.spades]) =>
    JokerCard(cardId: cardId, rank: rank, suit: suit);

JokerCard joker(String cardId) => JokerCard(cardId: cardId, rank: 0, suit: null);

JokerSeat seat(String playerId, int index, List<JokerCard> hand,
        {int? finishRank}) =>
    JokerSeat(
      playerId: playerId,
      seatIndex: index,
      nickname: playerId,
      hand: hand,
      finishRank: finishRank,
    );

/// Builds a running state with a started turn. Handles default to
/// `h-secret-<n>` mapping to the target's cards in hand order.
JokerState midTurnState({
  required List<JokerSeat> seats,
  required int drawer,
  required int target,
  int turn = 1,
  List<String> finishOrder = const [],
}) {
  final targetCards = [for (final c in seats[target].hand) c.cardId];
  final order = [for (var i = 0; i < targetCards.length; i++) 'h-secret-${i + 1}'];
  return JokerState(
    rules: const JokerRules(),
    seats: seats,
    removedPairs: const [],
    finishOrder: finishOrder,
    turnNumber: turn,
    drawerIndex: drawer,
    targetIndex: target,
    handles: {for (var i = 0; i < order.length; i++) order[i]: targetCards[i]},
    handleOrder: order,
    acks: const [],
    loserId: null,
    lastAction: null,
  );
}

GameCommand draw(String playerId, String? turnId, String handle) => GameCommand(
      commandId: 'cmd-$playerId-$turnId-$handle',
      playerId: playerId,
      type: 'DRAW_CARD',
      turnId: turnId,
      data: {'handle': handle},
    );

GameCommand command(String playerId, String type, {String? turnId, Map<String, dynamic> data = const {}}) =>
    GameCommand(
      commandId: 'cmd-$playerId-$type-${turnId ?? ''}-${data.hashCode}',
      playerId: playerId,
      type: type,
      turnId: turnId,
      data: data,
    );

List<GamePlayer> players(int n) => [
      for (var i = 0; i < n; i++)
        GamePlayer(playerId: 'p$i', seatIndex: i, nickname: 'P$i'),
    ];

List<String> typesOf(List<GameEvent> events) => [for (final e in events) e.type];
