import 'package:game_core/game_core.dart';

import 'countdown_definition.dart';
import 'countdown_state.dart';

/// Countdown engine: counter starts at [countdownStart]; players take 1–3 in
/// seat order; whoever takes the counter to 0 loses.
///
/// Events: GAME_STARTED, TURN_STARTED, TAKEN, GAME_FINISHED.
class CountdownEngine implements GameEngine {
  @override
  GameDefinition get definition => countdownDefinition;

  @override
  GameTransition init(GameSetup setup, GameContext ctx) {
    final players = setup.players;
    if (players.length < countdownDefinition.minPlayers ||
        players.length > countdownDefinition.maxPlayers) {
      throw ArgumentError.value(players.length, 'players', 'must be 2..8');
    }
    final state = CountdownState(
      players: players,
      counter: countdownStart,
      currentIndex: 0,
      turnNumber: 1,
      loserId: null,
    );
    return GameTransition(state, [
      GameEvent(type: 'GAME_STARTED', publicData: {
        'playerCount': players.length,
        'counter': countdownStart,
        'startingPlayerId': players.first.playerId,
      }),
      _turnStarted(state),
    ]);
  }

  @override
  CommandRejection? validate(GameState gs, GameCommand cmd) {
    final s = gs as CountdownState;
    if (cmd.type != 'TAKE') {
      return CommandRejection('INVALID_COMMAND', 'unknown command ${cmd.type}');
    }
    if (s.finished) {
      return const CommandRejection('INVALID_STATE', 'game finished');
    }
    if (s.currentPlayerId != cmd.playerId) {
      return const CommandRejection('NOT_YOUR_TURN', 'not your turn');
    }
    if (cmd.turnId == null) {
      return const CommandRejection('INVALID_COMMAND', 'turnId required');
    }
    if (cmd.turnId != s.turnId) {
      return const CommandRejection('STALE_TURN', 'turn already changed');
    }
    final amount = cmd.data['amount'];
    if (amount is! int || amount < 1 || amount > s.maxTake) {
      return CommandRejection(
          'INVALID_COMMAND', 'amount must be 1..${s.maxTake}');
    }
    return null;
  }

  @override
  GameTransition apply(GameState gs, GameCommand cmd, GameContext ctx) {
    final s = gs as CountdownState;
    if (cmd.type != 'TAKE') {
      throw StateError('apply called with unvalidated command ${cmd.type}');
    }
    final amount = cmd.data['amount'] as int;
    final remaining = s.counter - amount;
    final events = <GameEvent>[
      GameEvent(type: 'TAKEN', publicData: {
        'turnId': s.turnId,
        'playerId': cmd.playerId,
        'amount': amount,
        'counter': remaining,
      }),
    ];

    if (remaining == 0) {
      final done = s.copyWith(
        counter: 0,
        currentIndex: -1,
        loserId: cmd.playerId,
      );
      events.add(GameEvent(type: 'GAME_FINISHED', publicData: {
        'ranking': done.ranking,
        'loserId': cmd.playerId,
      }));
      return GameTransition(done, events);
    }

    final next = s.copyWith(
      counter: remaining,
      currentIndex: (s.currentIndex + 1) % s.players.length,
      turnNumber: s.turnNumber + 1,
    );
    events.add(_turnStarted(next));
    return GameTransition(next, events);
  }

  @override
  String? currentTurnId(GameState state) => (state as CountdownState).turnId;

  @override
  Map<String, dynamic> publicView(GameState gs) {
    final s = gs as CountdownState;
    return {
      'gameId': 'countdown',
      'turnId': s.turnId,
      'phase': s.finished ? 'FINISHED' : 'PLAYING',
      'currentPlayerId': s.currentPlayerId,
      'counter': s.counter,
      'maxTake': s.maxTake,
      'turnNumber': s.turnNumber,
      'players': [
        for (final p in s.players)
          {'playerId': p.playerId, 'seatIndex': p.seatIndex, 'nickname': p.nickname},
      ],
      'loserId': s.loserId,
      'ranking': s.finished ? s.ranking : null,
    };
  }

  @override
  Map<String, dynamic> privateView(GameState gs, String playerId) {
    final s = gs as CountdownState;
    final isCurrent = s.currentPlayerId == playerId;
    return {
      'playerId': playerId,
      'isCurrentPlayer': isCurrent,
      'allowedAmounts': isCurrent
          ? [for (var a = 1; a <= s.maxTake; a++) a]
          : <int>[],
    };
  }

  @override
  GameResult? result(GameState gs) {
    final s = gs as CountdownState;
    if (!s.finished) return null;
    return GameResult(
      ranking: s.ranking,
      losers: [s.loserId!],
      summary: {'turns': s.turnNumber},
    );
  }

  @override
  void checkInvariants(GameState state) =>
      checkCountdownInvariants(state as CountdownState);

  @override
  GameState onPause(GameState state) => state;

  @override
  GameTransition onResume(GameState state, GameContext ctx) =>
      GameTransition(state, const []);
}

GameEvent _turnStarted(CountdownState s) => GameEvent(type: 'TURN_STARTED', publicData: {
      'turnId': s.turnId,
      'currentPlayerId': s.currentPlayerId,
      'counter': s.counter,
      'maxTake': s.maxTake,
    });
