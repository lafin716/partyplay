import 'package:game_core/game_core.dart';

/// Counter value at the start of every game.
const int countdownStart = 21;

/// Largest number a player may take in one turn.
const int countdownMaxTake = 3;

/// Immutable state of one countdown game.
///
/// [currentIndex] indexes [players] (seat order) and is -1 once finished.
/// [loserId] is non-null exactly when the game is finished.
class CountdownState extends GameState {
  const CountdownState({
    required this.players,
    required this.counter,
    required this.currentIndex,
    required this.turnNumber,
    required this.loserId,
  });

  final List<GamePlayer> players;
  final int counter;
  final int currentIndex;

  /// Number of turns started so far (1 for the first turn). After finish it
  /// equals the number of TAKE commands accepted.
  final int turnNumber;
  final String? loserId;

  bool get finished => loserId != null;

  String? get currentPlayerId =>
      finished ? null : players[currentIndex].playerId;

  String? get turnId => finished ? null : 't$turnNumber';

  /// Largest legal amount right now (0 when finished).
  int get maxTake {
    if (finished) return 0;
    return counter < countdownMaxTake ? counter : countdownMaxTake;
  }

  /// Non-losers in seat order, then the loser. Empty until finished.
  List<String> get ranking {
    if (!finished) return const [];
    return [
      for (final p in players)
        if (p.playerId != loserId) p.playerId,
      loserId!,
    ];
  }

  CountdownState copyWith({
    int? counter,
    int? currentIndex,
    int? turnNumber,
    String? loserId,
  }) =>
      CountdownState(
        players: players,
        counter: counter ?? this.counter,
        currentIndex: currentIndex ?? this.currentIndex,
        turnNumber: turnNumber ?? this.turnNumber,
        loserId: loserId ?? this.loserId,
      );

  @override
  Map<String, dynamic> toJson() => {
        'players': [for (final p in players) p.toJson()],
        'counter': counter,
        'currentIndex': currentIndex,
        'turnNumber': turnNumber,
        'loserId': loserId,
      };
}

/// Throws [StateError] if [s] violates a countdown invariant.
void checkCountdownInvariants(CountdownState s) {
  void fail(String message) => throw StateError('countdown invariant: $message');

  if (s.players.length < 2 || s.players.length > 8) {
    fail('player count ${s.players.length} outside 2..8');
  }
  if (s.counter < 0 || s.counter > countdownStart) {
    fail('counter ${s.counter} outside 0..$countdownStart');
  }
  if (s.turnNumber < 1) fail('turnNumber ${s.turnNumber} < 1');
  if (s.finished) {
    if (s.counter != 0) fail('finished with counter ${s.counter}');
    if (s.currentIndex != -1) fail('finished with currentIndex set');
    if (!s.players.any((p) => p.playerId == s.loserId)) {
      fail('loser ${s.loserId} is not a player');
    }
  } else {
    if (s.counter < 1) fail('running with counter ${s.counter}');
    if (s.currentIndex < 0 || s.currentIndex >= s.players.length) {
      fail('currentIndex ${s.currentIndex} out of range');
    }
  }
}
