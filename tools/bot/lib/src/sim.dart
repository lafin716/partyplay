import 'dart:convert';
import 'dart:math';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';

import 'hosted_room.dart';
import 'bot_player.dart';
import 'stats.dart';

/// Parameters for one `sim` run.
class SimConfig {
  const SimConfig({
    this.players = 4,
    this.games = 1,
    this.game = 'joker',
    this.tls = false,
    this.port = 0,
    this.kill,
    this.seed,
    this.timings,
  });

  /// Total seats including the in-process host (2..8).
  final int players;
  final int games;
  final String game;
  final bool tls;
  final int port;
  final KillPlan? kill;
  final int? seed;

  /// Null uses the production-shaped [RoomTimings] defaults.
  final RoomTimings? timings;

  void validate() {
    if (players < 2 || players > 8) {
      throw ArgumentError('--players must be 2..8, got $players');
    }
    if (games < 1) throw ArgumentError('--games must be >= 1, got $games');
    if (game != 'joker' && game != 'countdown') {
      throw ArgumentError('--game must be joker or countdown, got $game');
    }
  }
}

/// Result of one `sim` run. [toJson] is the schema documented in tools/README.md.
class SimReport {
  SimReport({
    required this.config,
    required this.gamesCompleted,
    required this.snapshotMatches,
    required this.snapshotMismatches,
    required this.joinMs,
    required this.commands,
    required this.byType,
    required this.counters,
    required this.wallClockMs,
    required this.failures,
    this.kills = 0,
  });

  final SimConfig config;
  final int gamesCompleted;
  final int snapshotMatches;
  final List<String> snapshotMismatches;
  final LatencyStats joinMs;
  final LatencyStats commands;
  final Map<String, Object> byType;
  final BotCounters counters;
  final int wallClockMs;

  /// Socket kills actually fired (KillPlan).
  final int kills;

  /// Hard failures (unexpected errors, step failures, mismatches). Empty = passed.
  final List<String> failures;

  bool get passed => failures.isEmpty;

  Map<String, Object?> toJson() => {
        'schema': 'partyplay.sim/1',
        'players': config.players,
        'games': config.games,
        'game': config.game,
        'tls': config.tls,
        'killPlan': config.kill == null
            ? null
            : {
                'guestIndex': config.kill!.guestIndex,
                'afterAcceptedMoves': config.kill!.afterAcceptedMoves,
              },
        'gamesCompleted': gamesCompleted,
        'snapshotMatches': snapshotMatches,
        'snapshotMismatches': snapshotMismatches,
        'joinMs': joinMs.toJson(),
        'commandLatencyMs': commands.toJson(),
        'commandLatencyByType': byType,
        'errors': {
          'expected': counters.expected,
          'knownGaps': counters.knownGaps,
          'unexpected': counters.unexpected,
        },
        'movesAccepted': counters.movesAccepted,
        'wallClockMs': wallClockMs,
        'kills': kills,
        'failures': failures,
        'passed': passed,
      };

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());
}

/// Runs an in-process host plus (players - 1) bot clients over real loopback
/// sockets, plays [SimConfig.games] full games in the same room, and checks
/// that every client's final public snapshot equals the host's.
Future<SimReport> runSim(
  SimConfig config, {
  void Function(String line)? log,
  int? randomSeed,
}) async {
  config.validate();
  final timings = config.timings ?? const RoomTimings();
  final random = Random(randomSeed ?? config.seed ?? DateTime.now().microsecondsSinceEpoch);
  final recorder = LatencyRecorder();
  final counters = BotCounters();
  final failures = <String>[];
  final wall = Stopwatch()..start();

  final room = await HostedRoom.open(
    maxPlayers: config.players,
    config: HostConfig(port: config.port, secure: config.tls),
    timings: timings,
    recorder: recorder,
    counters: counters,
    random: random,
    log: log,
  );

  var gamesCompleted = 0;
  var matches = 0;
  var killsFired = 0;
  final mismatches = <String>[];
  try {
    await room.joinHost('host');
    final invite = RoomInvite.parse(room.invite.toUri().toString());
    for (var i = 1; i < config.players; i++) {
      await room.joinGuest(invite, 'bot-$i');
    }
    final result = await room.playGames(
      gameId: config.game,
      games: config.games,
      expectedPlayers: config.players,
      kill: config.kill,
    );
    gamesCompleted = result.gamesPlayed;
    matches = result.snapshotsMatched;
    killsFired = result.kills;
    mismatches.addAll(result.mismatches);
  } on DirectorStepFailed catch (e) {
    failures.add(e.toString());
  } finally {
    await room.dispose();
  }
  wall.stop();

  if (mismatches.isNotEmpty) failures.add('snapshot mismatches: ${mismatches.length}');
  if (counters.unexpected.isNotEmpty) {
    failures.add('unexpected errors: ${counters.unexpected.length}');
  }
  if (gamesCompleted < config.games && failures.isEmpty) {
    failures.add('completed $gamesCompleted of ${config.games} games');
  }

  return SimReport(
    config: config,
    gamesCompleted: gamesCompleted,
    snapshotMatches: matches,
    snapshotMismatches: mismatches,
    joinMs: recorder.joins,
    commands: recorder.allCommands,
    byType: recorder.byTypeJson(),
    counters: counters,
    wallClockMs: wall.elapsedMilliseconds,
    failures: failures,
    kills: killsFired,
  );
}
