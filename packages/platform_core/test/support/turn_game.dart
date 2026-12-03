import 'package:game_core/game_core.dart';

/// Minimal turn-based test game. Each player holds three cards and plays
/// them in turn order. Hands are private, scores are public. Exists only to
/// exercise platform_core; it is not a PartyPlay game.
class TurnGameModule implements GameModule {
  TurnGameModule({
    this.gameId = 'turn_game',
    this.gameVersion = 1,
    this.inputLock = Duration.zero,
  });

  final String gameId;
  final int gameVersion;

  /// Lock applied after every accepted play (see GameTransition.inputLock).
  final Duration inputLock;

  @override
  GameDefinition get definition => GameDefinition(
        gameId: gameId,
        gameVersion: gameVersion,
        displayName: 'Turn Game (test)',
        description: 'Test fixture',
        thumbnail: '',
        minPlayers: 2,
        maxPlayers: 8,
        estimatedDuration: const Duration(minutes: 5),
        category: GameCategory.test,
        supportsReconnect: true,
      );

  @override
  GameEngine createEngine() =>
      TurnGameEngine(definition, inputLock: inputLock);
}

class TurnState extends GameState {
  const TurnState({
    required this.order,
    required this.hands,
    required this.scores,
    required this.moves,
    required this.maxMoves,
  });

  final List<String> order;
  final Map<String, List<int>> hands;
  final Map<String, int> scores;
  final int moves;
  final int maxMoves;

  bool get finished => moves >= maxMoves;

  String? get currentPlayer => finished ? null : order[moves % order.length];

  @override
  Map<String, dynamic> toJson() => {
        'order': order,
        'moves': moves,
        'maxMoves': maxMoves,
        'scores': scores,
      };
}

class TurnGameEngine implements GameEngine {
  TurnGameEngine(this._definition, {this.inputLock = Duration.zero});

  final GameDefinition _definition;
  final Duration inputLock;

  @override
  GameDefinition get definition => _definition;

  @override
  GameTransition init(GameSetup setup, GameContext ctx) {
    final order = [for (final p in setup.players) p.playerId];
    final hands = <String, List<int>>{
      for (final p in setup.players)
        p.playerId: [p.seatIndex * 10 + 1, p.seatIndex * 10 + 2, p.seatIndex * 10 + 3],
    };
    final state = TurnState(
      order: order,
      hands: hands,
      scores: {for (final pid in order) pid: 0},
      moves: 0,
      maxMoves: order.length * 2,
    );
    return GameTransition(state, [
      GameEvent(type: 'game_started', publicData: {'order': order}),
    ]);
  }

  @override
  CommandRejection? validate(GameState state, GameCommand cmd) {
    final s = state as TurnState;
    if (cmd.type != 'play') {
      return const CommandRejection('INVALID_COMMAND', 'unknown command');
    }
    if (cmd.turnId != null && cmd.turnId != currentTurnId(s)) {
      return const CommandRejection('STALE_TURN', 'turn already advanced');
    }
    if (s.currentPlayer != cmd.playerId) {
      return const CommandRejection('NOT_YOUR_TURN', 'not your turn');
    }
    final card = cmd.data['card'];
    if (card is! int || !s.hands[cmd.playerId]!.contains(card)) {
      return const CommandRejection('INVALID_COMMAND', 'card not in hand');
    }
    return null;
  }

  @override
  GameTransition apply(GameState state, GameCommand cmd, GameContext ctx) {
    final s = state as TurnState;
    final card = cmd.data['card'] as int;
    final hands = {
      for (final e in s.hands.entries)
        e.key: e.key == cmd.playerId
            ? (List<int>.of(e.value)..remove(card))
            : e.value,
    };
    final scores = {...s.scores, cmd.playerId: s.scores[cmd.playerId]! + card};
    final next = TurnState(
      order: s.order,
      hands: hands,
      scores: scores,
      moves: s.moves + 1,
      maxMoves: s.maxMoves,
    );
    return GameTransition(
      next,
      [
        GameEvent(
          type: 'played',
          publicData: {'playerId': cmd.playerId, 'card': card},
          privateData: {
            cmd.playerId: {'hand': hands[cmd.playerId]},
          },
        ),
      ],
      inputLock: inputLock,
    );
  }

  @override
  String? currentTurnId(GameState state) {
    final s = state as TurnState;
    return s.finished ? null : 'turn-${s.moves}';
  }

  @override
  Map<String, dynamic> publicView(GameState state) {
    final s = state as TurnState;
    return {
      'turnIndex': s.moves,
      'currentPlayer': s.currentPlayer,
      'scores': s.scores,
      'handCounts': {for (final e in s.hands.entries) e.key: e.value.length},
      'finished': s.finished,
    };
  }

  @override
  Map<String, dynamic> privateView(GameState state, String playerId) {
    final s = state as TurnState;
    return {'hand': List<int>.of(s.hands[playerId] ?? const [])};
  }

  @override
  GameResult? result(GameState state) {
    final s = state as TurnState;
    if (!s.finished) return null;
    final ranking = [...s.order]
      ..sort((a, b) => s.scores[b]!.compareTo(s.scores[a]!));
    return GameResult(ranking: ranking, summary: {'scores': s.scores});
  }

  @override
  void checkInvariants(GameState state) {}

  @override
  GameState onPause(GameState state) => state;

  @override
  GameTransition onResume(GameState state, GameContext ctx) =>
      GameTransition(state, const []);
}
