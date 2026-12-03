import 'package:game_core/game_core.dart';

import 'joker_engine.dart';
import 'joker_rules.dart';
import 'joker_state.dart';

/// Outcome of one bot-played game.
class JokerSimulationResult {
  const JokerSimulationResult({
    required this.seed,
    required this.playerCount,
    required this.draws,
    required this.loserId,
    required this.ranking,
    required this.noiseRejected,
    required this.shuffles,
  });

  final int seed;
  final int playerCount;

  /// Number of DRAW_CARD commands accepted (== turns played).
  final int draws;
  final String loserId;
  final List<String> ranking;

  /// Invalid / duplicate / locked commands that were correctly refused.
  final int noiseRejected;
  final int shuffles;
}

/// Aggregated results of [runJokerSimulations].
class JokerSimulationReport {
  JokerSimulationReport();

  int games = 0;
  int totalNoiseRejected = 0;
  int totalShuffles = 0;
  final Map<int, int> gamesByPlayerCount = {};
  final Map<int, int> totalDrawsByPlayerCount = {};
  final Map<int, int> minDrawsByPlayerCount = {};
  final Map<int, int> maxDrawsByPlayerCount = {};

  void add(JokerSimulationResult r) {
    games++;
    totalNoiseRejected += r.noiseRejected;
    totalShuffles += r.shuffles;
    final n = r.playerCount;
    gamesByPlayerCount[n] = (gamesByPlayerCount[n] ?? 0) + 1;
    totalDrawsByPlayerCount[n] = (totalDrawsByPlayerCount[n] ?? 0) + r.draws;
    final prevMin = minDrawsByPlayerCount[n];
    minDrawsByPlayerCount[n] =
        prevMin == null || r.draws < prevMin ? r.draws : prevMin;
    final prevMax = maxDrawsByPlayerCount[n];
    maxDrawsByPlayerCount[n] =
        prevMax == null || r.draws > prevMax ? r.draws : prevMax;
  }

  double averageDraws(int playerCount) {
    final g = gamesByPlayerCount[playerCount];
    if (g == null || g == 0) return 0;
    return totalDrawsByPlayerCount[playerCount]! / g;
  }
}

/// Player count for game [index]: cycles through 2..8.
int simulationPlayerCount(int index) => 2 + index % 7;

/// Plays [games] complete games through [GameSession] with bot players.
///
/// Game i uses seed `seed + i * 7919` and player count
/// [simulationPlayerCount]`(i)`. Starting player alternates between seat0 and
/// random so both settings are exercised.
JokerSimulationReport runJokerSimulations({
  required int games,
  required int seed,
  bool noise = true,
  void Function(JokerSimulationResult)? onGame,
}) {
  final report = JokerSimulationReport();
  for (var i = 0; i < games; i++) {
    final result = simulateJokerGame(
      seed: seed + i * 7919,
      playerCount: simulationPlayerCount(i),
      startingPlayer:
          i.isEven ? JokerStartingPlayer.seat0 : JokerStartingPlayer.random,
      noise: noise,
    );
    report.add(result);
    onGame?.call(result);
  }
  return report;
}

/// Plays one complete Joker game with bots.
///
/// Throws [StateError] if an invariant breaks, a legitimate bot command is
/// rejected, a noise command is accepted, or the game exceeds [maxTurns].
JokerSimulationResult simulateJokerGame({
  required int seed,
  required int playerCount,
  JokerStartingPlayer startingPlayer = JokerStartingPlayer.seat0,
  bool noise = true,
  int maxTurns = 5000,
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
  final engine = JokerEngine();
  final session = GameSession(
    sessionId: 'sim-$seed',
    engine: engine,
    setup: GameSetup(
      sessionId: 'sim-$seed',
      players: players,
      settings: {'startingPlayer': startingPlayer.name},
    ),
    contextFactory: () => GameContext(random: engineRandom, nowMs: now),
    clock: () => now,
  );

  session.start();
  engine.checkInvariants(session.state);

  var draws = 0;
  var shuffles = 0;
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
    if (draws >= maxTurns) {
      throw StateError('seed $seed exceeded $maxTurns turns');
    }
    // Past the 900 ms input lock of the previous DRAW_CARD.
    now += 1000;

    final pub = session.publicView();
    final drawer = pub['currentPlayerId'] as String;
    final otherId = 'p${(players.indexWhere((p) => p.playerId == drawer) + 1) % playerCount}';

    if (noise) {
      // Duplicate of the previously accepted command: no state change.
      if (lastAcceptedId != null) {
        final before = session.stateVersion;
        final out = session.handle(GameCommand(
          // Same sender as the original: idempotency is keyed per player.
          commandId: lastAcceptedId,
          playerId: lastAcceptedBy!,
          type: 'DRAW_CARD',
          turnId: session.currentTurnId,
          data: const {'handle': 'stale'},
        ));
        if (out is! CommandDuplicate) {
          throw StateError('resent commandId was not deduplicated: $out');
        }
        if (session.stateVersion != before) {
          throw StateError('duplicate changed stateVersion');
        }
        noiseRejected++;
      }
      // Wrong player, fresh turn id.
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: otherId,
          type: 'DRAW_CARD',
          turnId: session.currentTurnId,
          data: const {'handle': 'x'},
        )),
        'NOT_YOUR_TURN',
        'wrong player',
      );
      // Stale turn id.
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: drawer,
          type: 'DRAW_CARD',
          turnId: 'stale-turn',
          data: const {'handle': 'x'},
        )),
        'STALE_TURN',
        'stale turn',
      );
      // Unknown handle.
      expectRejected(
        session.handle(GameCommand(
          commandId: cid(),
          playerId: drawer,
          type: 'DRAW_CARD',
          turnId: session.currentTurnId,
          data: const {'handle': 'bogus-handle'},
        )),
        'INVALID_COMMAND',
        'bad handle',
      );
    }

    if (botRandom.nextInt(8) == 0) {
      final unfinished = [
        for (final p in pub['players'] as List)
          if (!(p as Map)['finished']) p['playerId'] as String,
      ];
      final shuffler = unfinished[botRandom.nextInt(unfinished.length)];
      final out = session.handle(GameCommand(
        commandId: cid(),
        playerId: shuffler,
        type: 'SHUFFLE_HAND',
      ));
      if (out is! CommandAccepted) throw StateError('shuffle rejected: $out');
      shuffles++;
      engine.checkInvariants(session.state);
    }

    final turnId = session.currentTurnId;
    final currentDrawer = session.publicView()['currentPlayerId'] as String;
    final handles = (session.privateView(currentDrawer)['targetHandles']
            as List)
        .cast<String>();
    if (handles.isEmpty) throw StateError('drawer has no handles');
    final handle = handles[botRandom.nextInt(handles.length)];

    final id = cid();
    final out = session.handle(GameCommand(
      commandId: id,
      playerId: currentDrawer,
      type: 'DRAW_CARD',
      turnId: turnId,
      data: {'handle': handle},
    ));
    if (out is! CommandAccepted) {
      throw StateError('legal draw rejected: $out (seed $seed, turn $turnId)');
    }
    lastAcceptedId = id;
    lastAcceptedBy = currentDrawer;
    draws++;
    engine.checkInvariants(session.state);

    if (noise && session.result == null) {
      // Input lock is active right after the draw: the next drawer's legal
      // command must be refused with INPUT_LOCKED without changing state.
      final nextDrawer = session.publicView()['currentPlayerId'] as String;
      final nextHandles = (session.privateView(nextDrawer)['targetHandles']
              as List)
          .cast<String>();
      final version = session.stateVersion;
      final locked = session.handle(GameCommand(
        commandId: cid(),
        playerId: nextDrawer,
        type: 'DRAW_CARD',
        turnId: session.currentTurnId,
        data: {'handle': nextHandles.first},
      ));
      expectRejected(locked, 'INPUT_LOCKED', 'input lock');
      if (session.stateVersion != version) {
        throw StateError('locked command changed state');
      }
    }
  }

  final result = session.result!;
  if (result.ranking.length != playerCount ||
      result.ranking.toSet().length != playerCount) {
    throw StateError('ranking does not cover all players: ${result.ranking}');
  }
  if (result.losers.length != 1 || result.losers.single != result.ranking.last) {
    throw StateError('loser mismatch: ${result.losers} vs ${result.ranking}');
  }
  final state = session.state as JokerState;
  if (state.loserId != result.losers.single) {
    throw StateError('state loserId differs from result');
  }

  // Every player acknowledges once; a second ack is refused.
  for (final p in players) {
    final out = session.handle(GameCommand(
      commandId: cid(),
      playerId: p.playerId,
      type: 'ACKNOWLEDGE_RESULT',
    ));
    if (out is! CommandAccepted) throw StateError('ack rejected: $out');
  }
  if (noise) {
    expectRejected(
      session.handle(GameCommand(
        commandId: cid(),
        playerId: players.first.playerId,
        type: 'ACKNOWLEDGE_RESULT',
      )),
      'INVALID_STATE',
      'second ack',
    );
    expectRejected(
      session.handle(GameCommand(
        commandId: cid(),
        playerId: players.first.playerId,
        type: 'DRAW_CARD',
        turnId: 't$draws',
        data: const {'handle': 'x'},
      )),
      'INVALID_STATE',
      'draw after finish',
    );
  }
  engine.checkInvariants(session.state);

  return JokerSimulationResult(
    seed: seed,
    playerCount: playerCount,
    draws: draws,
    loserId: result.losers.single,
    ranking: result.ranking,
    noiseRejected: noiseRejected,
    shuffles: shuffles,
  );
}
