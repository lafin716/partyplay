import 'package:game_core/game_core.dart';

import 'countdown_engine.dart';
import 'countdown_state.dart';

/// Outcome of one bot-played countdown game.
class CountdownSimulationResult {
  const CountdownSimulationResult({
    required this.seed,
    required this.playerCount,
    required this.takes,
    required this.loserId,
    required this.ranking,
    required this.noiseRejected,
  });

  final int seed;
  final int playerCount;

  /// Number of TAKE commands accepted (== turns played).
  final int takes;
  final String loserId;
  final List<String> ranking;

  /// Noise commands that were correctly refused.
  final int noiseRejected;
}

/// Aggregated results of [runCountdownSimulations].
class CountdownSimulationReport {
  CountdownSimulationReport();

  int games = 0;
  int totalNoiseRejected = 0;
  final Map<int, int> gamesByPlayerCount = {};
  final Map<int, int> totalTakesByPlayerCount = {};

  void add(CountdownSimulationResult r) {
    games++;
    totalNoiseRejected += r.noiseRejected;
    gamesByPlayerCount[r.playerCount] =
        (gamesByPlayerCount[r.playerCount] ?? 0) + 1;
    totalTakesByPlayerCount[r.playerCount] =
        (totalTakesByPlayerCount[r.playerCount] ?? 0) + r.takes;
  }

  double averageTakes(int playerCount) {
    final g = gamesByPlayerCount[playerCount];
    if (g == null || g == 0) return 0;
    return totalTakesByPlayerCount[playerCount]! / g;
  }
}

/// Player count for game [index]: cycles through 2..8.
int countdownSimulationPlayerCount(int index) => 2 + index % 7;

/// Plays [games] complete countdown games. Game i uses seed `seed + i * 7919`
/// and player count [countdownSimulationPlayerCount]`(i)`.
CountdownSimulationReport runCountdownSimulations({
  required int games,
  required int seed,
  bool noise = true,
  void Function(CountdownSimulationResult)? onGame,
}) {
  final report = CountdownSimulationReport();
  for (var i = 0; i < games; i++) {
    final result = simulateCountdownGame(
      seed: seed + i * 7919,
      playerCount: countdownSimulationPlayerCount(i),
      noise: noise,
    );
    report.add(result);
    onGame?.call(result);
  }
  return report;
}

/// Plays one complete countdown game through [GameSession] with a bot that
/// takes a seeded random legal amount. Throws [StateError] if an invariant
/// breaks, a legal take is refused, a noise command is accepted, the takes do
/// not sum to [countdownStart], or the game runs past [maxTurns].
CountdownSimulationResult simulateCountdownGame({
  required int seed,
  required int playerCount,
  bool noise = true,
  int maxTurns = 100,
}) {
  if (playerCount < 2 || playerCount > 8) {
    throw ArgumentError.value(playerCount, 'playerCount', 'must be 2..8');
  }
  final engineRandom = SeededRandomSource(seed);
  final botRandom = SeededRandomSource(seed * 31 + 7);
  var now = 1000000;
  var commandSeq = 0;
  String cid() => 'cmd-${++commandSeq}';

  final players = [
    for (var i = 0; i < playerCount; i++)
      GamePlayer(playerId: 'p$i', seatIndex: i, nickname: 'Bot $i'),
  ];
  final engine = CountdownEngine();
  final session = GameSession(
    sessionId: 'sim-$seed',
    engine: engine,
    setup: GameSetup(sessionId: 'sim-$seed', players: players),
    contextFactory: () => GameContext(random: engineRandom, nowMs: now),
    clock: () => now,
  );

  session.start();
  engine.checkInvariants(session.state);

  var takes = 0;
  var takenTotal = 0;
  var noiseRejected = 0;
  String? lastAcceptedId;
  String? lastAcceptedBy;

  void expectRejected(CommandOutcome out, String code, String what) {
    if (out is! CommandRejected || out.rejection.code != code) {
      throw StateError('$what: expected $code, got $out');
    }
    noiseRejected++;
  }

  while (session.result == null) {
    if (takes >= maxTurns) {
      throw StateError('seed $seed exceeded $maxTurns turns');
    }
    now += 1000;
    final pub = session.publicView();
    final current = pub['currentPlayerId'] as String;
    final turnId = pub['turnId'] as String;
    final maxTake = pub['maxTake'] as int;
    final other = 'p${(players.indexWhere((p) => p.playerId == current) + 1) % playerCount}';

    if (noise) {
      if (lastAcceptedId != null) {
        final before = session.stateVersion;
        final out = session.handle(GameCommand(
          // Same sender as the original: idempotency is keyed per player.
          commandId: lastAcceptedId,
          playerId: lastAcceptedBy!,
          type: 'TAKE',
          turnId: turnId,
          data: const {'amount': 1},
        ));
        if (out is! CommandDuplicate || session.stateVersion != before) {
          throw StateError('resent commandId was not deduplicated: $out');
        }
        noiseRejected++;
      }
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: other,
          type: 'TAKE',
          turnId: turnId,
          data: const {'amount': 1},
        )),
        'NOT_YOUR_TURN',
        'wrong player',
      );
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: current,
          type: 'TAKE',
          turnId: 'stale-turn',
          data: const {'amount': 1},
        )),
        'STALE_TURN',
        'stale turn',
      );
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: current,
          type: 'TAKE',
          turnId: turnId,
          data: {'amount': maxTake + 1},
        )),
        'INVALID_COMMAND',
        'over max take',
      );
    }

    final amount = 1 + botRandom.nextInt(maxTake);
    final id = cid();
    final out = session.handle(GameCommand(
      commandId: id,
      playerId: current,
      type: 'TAKE',
      turnId: turnId,
      data: {'amount': amount},
    ));
    if (out is! CommandAccepted) {
      throw StateError('legal take rejected: $out (seed $seed, turn $turnId)');
    }
    lastAcceptedId = id;
    lastAcceptedBy = current;
    takes++;
    takenTotal += amount;
    engine.checkInvariants(session.state);

    if (noise && session.result == null) {
      // Input has no lock in this game; the next turn's stale id must still
      // be refused, and the drawer's own old turn id must not be reused.
      final next = session.publicView()['currentPlayerId'] as String;
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: next,
          type: 'TAKE',
          turnId: turnId,
          data: const {'amount': 1},
        )),
        'STALE_TURN',
        'previous turn id',
      );
    }
  }

  if (takenTotal != countdownStart) {
    throw StateError('takes sum to $takenTotal, expected $countdownStart');
  }
  final result = session.result!;
  if (result.ranking.length != playerCount ||
      result.ranking.toSet().length != playerCount) {
    throw StateError('ranking does not cover all players: ${result.ranking}');
  }
  if (result.losers.single != result.ranking.last) {
    throw StateError('loser is not last in ranking');
  }

  if (noise) {
    expectRejected(
      session.handle(GameCommand(
        commandId: cid(),
        playerId: players.first.playerId,
        type: 'TAKE',
        turnId: 't$takes',
        data: const {'amount': 1},
      )),
      'INVALID_STATE',
      'take after finish',
    );
  }
  engine.checkInvariants(session.state);

  return CountdownSimulationResult(
    seed: seed,
    playerCount: playerCount,
    takes: takes,
    loserId: result.losers.single,
    ranking: result.ranking,
    noiseRejected: noiseRejected,
  );
}
