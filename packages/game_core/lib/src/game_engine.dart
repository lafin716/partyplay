import 'game_definition.dart';
import 'random_source.dart';

/// A participant as seen by a game: identity + physical seat.
class GamePlayer {
  const GamePlayer({
    required this.playerId,
    required this.seatIndex,
    required this.nickname,
  });

  final String playerId;

  /// Physical seat. Seat i+1 sits to the LEFT of seat i (circular).
  final int seatIndex;
  final String nickname;

  Map<String, dynamic> toJson() =>
      {'playerId': playerId, 'seatIndex': seatIndex, 'nickname': nickname};
}

/// Input for [GameEngine.init].
class GameSetup {
  GameSetup({
    required this.sessionId,
    required List<GamePlayer> players,
    this.settings = const {},
  }) : players = List.unmodifiable(
            [...players]..sort((a, b) => a.seatIndex.compareTo(b.seatIndex)));

  final String sessionId;

  /// Players sorted by seatIndex (circular physical order).
  final List<GamePlayer> players;
  final Map<String, Object> settings;
}

/// Everything non-deterministic an engine may use. Injected, never global.
class GameContext {
  const GameContext({required this.random, required this.nowMs});
  final RandomSource random;
  final int nowMs;
}

/// Opaque, engine-owned immutable state. Must be serializable for debugging
/// and invariant checks (never sent to clients as-is).
abstract class GameState {
  const GameState();
  Map<String, dynamic> toJson();
}

/// Command already authenticated by the host: [playerId] comes from the
/// verified connection, never from the client payload.
class GameCommand {
  const GameCommand({
    required this.commandId,
    required this.playerId,
    required this.type,
    this.data = const {},
    this.turnId,
  });

  final String commandId;
  final String playerId;
  final String type;
  final Map<String, dynamic> data;

  /// Turn the client believed was current; stale values are rejected.
  final String? turnId;
}

/// A game event. [publicData] goes to everyone; [privateData] entries are
/// merged only for the matching player. Secrets MUST only live in
/// [privateData].
class GameEvent {
  const GameEvent({
    required this.type,
    this.publicData = const {},
    this.privateData = const {},
  });

  final String type;
  final Map<String, dynamic> publicData;
  final Map<String, Map<String, dynamic>> privateData;

  Map<String, dynamic> dataFor(String playerId) {
    final p = privateData[playerId];
    if (p == null) return publicData;
    return {...publicData, 'private': p};
  }
}

/// Machine readable rejection. [code] uses protocol ErrorCode wire values
/// (e.g. 'NOT_YOUR_TURN', 'STALE_TURN', 'INVALID_COMMAND').
class CommandRejection {
  const CommandRejection(this.code, [this.message = '']);
  final String code;
  final String message;
  @override
  String toString() => 'CommandRejection($code: $message)';
}

/// Result of applying a valid command / initializing.
class GameTransition {
  const GameTransition(this.state, this.events,
      {this.inputLock = Duration.zero});
  final GameState state;
  final List<GameEvent> events;

  /// Short host-managed window in which new turn commands are refused so
  /// clients can play animations. Never a precondition for state commit.
  final Duration inputLock;
}

/// Final outcome of a game.
class GameResult {
  const GameResult({
    required this.ranking,
    this.losers = const [],
    this.summary = const {},
  });

  /// Player ids in finishing order (1st first). Losers are at the end.
  final List<String> ranking;
  final List<String> losers;
  final Map<String, dynamic> summary;

  Map<String, dynamic> toJson() =>
      {'ranking': ranking, 'losers': losers, 'summary': summary};
}

/// Pure rule engine of one game. Implementations must be deterministic given
/// the [GameContext] (same random source + inputs → same output) and must not
/// depend on Flutter, IO or globals.
abstract class GameEngine {
  GameDefinition get definition;

  /// Creates the initial state (deal, setup) and initial events.
  GameTransition init(GameSetup setup, GameContext ctx);

  /// Returns null when [cmd] is valid in [state], otherwise the rejection.
  CommandRejection? validate(GameState state, GameCommand cmd);

  /// Applies a command that passed [validate]. Must not mutate [state].
  GameTransition apply(GameState state, GameCommand cmd, GameContext ctx);

  /// Current turn identifier (changes every turn), or null.
  String? currentTurnId(GameState state);

  /// State safe for every participant.
  Map<String, dynamic> publicView(GameState state);

  /// State only [playerId] may see (own hand, own handles...).
  Map<String, dynamic> privateView(GameState state, String playerId);

  /// Non-null once the game is finished.
  GameResult? result(GameState state);

  /// Throws [StateError] if an invariant is violated (tests / debug builds).
  void checkInvariants(GameState state) {}

  /// Lifecycle hooks (default: state unchanged).
  ///
  /// Engines should `extends GameEngine` to inherit these defaults (and
  /// [checkInvariants]); with `implements` every hook must be overridden.
  /// Note: commands may legitimately emit no events (e.g. ACKNOWLEDGE_RESULT);
  /// the host still broadcasts fresh snapshots after every accepted command.
  GameState onPause(GameState state) => state;
  GameTransition onResume(GameState state, GameContext ctx) =>
      GameTransition(state, const []);
}

/// Factory registered in the [GameRegistry]; one engine per session.
abstract class GameModule {
  GameDefinition get definition;
  GameEngine createEngine();
}
