import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:bot_cli/bot_cli.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';

/// Schema id written into every report.
const String kPerfSchema = 'partyplay.perf/1';

/// Spec targets. Reported with pass/fail; never presented as device numbers.
const double kTargetCommandP95Ms = 100;
const double kTargetJoinP95Ms = 3000;
const double kTargetResyncP95Ms = 2000;

/// Memory pass rule: median RSS of the last quarter of games may exceed the
/// median of the first quarter by at most this percentage.
const double kMemoryMaxGrowthPct = 10;

/// Everything one perf run needs. Built by the CLI or by tests.
class PerfConfig {
  const PerfConfig({
    this.scenarios = const {'join', 'command', 'resync', 'memory'},
    this.secure = const [false],
    this.joinRuns = 20,
    this.joinSeats = 8,
    this.commandPlayers = const [2, 4, 8],
    this.commandGames = 2,
    this.resyncPlayers = 4,
    this.resyncGame = 'joker',
    this.resyncKills = 10,
    this.resyncGap = 3,
    this.memoryGames = 200,
    this.memoryGame = 'countdown',
    this.memoryPlayers = 4,
    this.fastTimings = false,
    this.jsonPath,
    this.seed = 20261202,
  });

  final Set<String> scenarios;

  /// One entry per transport run: false = ws, true = wss (fingerprint pinned).
  final List<bool> secure;
  final int joinRuns;

  /// Seats per room including the host's loopback seat.
  final int joinSeats;
  final List<int> commandPlayers;
  final int commandGames;
  final int resyncPlayers;
  final String resyncGame;
  final int resyncKills;
  final int resyncGap;
  final int memoryGames;
  final String memoryGame;
  final int memoryPlayers;
  final bool fastTimings;
  final String? jsonPath;
  final int seed;

  RoomTimings get timings => _timingsFor(fastTimings);

  Map<String, Object?> toJson() => {
        'scenarios': (scenarios.toList()..sort()),
        'transports': [for (final s in secure) s ? 'wss' : 'ws'],
        'joinRuns': joinRuns,
        'joinSeats': joinSeats,
        'commandPlayers': commandPlayers,
        'commandGamesPerPlayerCount': commandGames,
        'resyncPlayers': resyncPlayers,
        'resyncGame': resyncGame,
        'resyncKills': resyncKills,
        'resyncGapMoves': resyncGap,
        'memoryGames': memoryGames,
        'memoryGame': memoryGame,
        'memoryPlayers': memoryPlayers,
        'timings': fastTimings
            ? 'fast (test-shaped, bot_cli fastTimings())'
            : 'production (RoomTimings() defaults)',
        'seed': seed,
      };
}

RoomTimings _timingsFor(bool fast) => fast ? fastTimings() : const RoomTimings();

/// Outcome of a whole run.
class PerfReport {
  PerfReport({
    required this.config,
    required this.scenarios,
    required this.targets,
    required this.failures,
    required this.wallClockMs,
    required this.startedAt,
  });

  final PerfConfig config;

  /// transport name -> { scenario name -> result }.
  final Map<String, Object?> scenarios;
  final List<Map<String, Object?>> targets;

  /// Correctness failures (parity, unexpected errors, failed steps).
  /// Empty = pass. Performance targets do not affect this.
  final List<String> failures;
  final int wallClockMs;
  final DateTime startedAt;

  bool get passed => failures.isEmpty;

  Map<String, Object?> toJson() => {
        'schema': kPerfSchema,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'wallClockMs': wallClockMs,
        'environment': {
          'os': Platform.operatingSystem,
          'osVersion': Platform.operatingSystemVersion,
          'dart': Platform.version.split(' ').first,
          'cpus': Platform.numberOfProcessors,
          'network': 'localhost loopback (127.0.0.1) only; NOT LAN or device numbers',
        },
        'config': config.toJson(),
        'scenarios': scenarios,
        'targets': targets,
        'targetsMet': targets.every((t) => t['pass'] == true),
        'failures': failures,
        'passed': passed,
      };
}

/// Runs every requested scenario in order and returns the combined report.
Future<PerfReport> runPerf(PerfConfig config, {void Function(String line)? log}) async {
  final started = DateTime.now();
  final wall = Stopwatch()..start();
  final failures = <String>[];
  final results = <String, Object?>{};
  final targets = <Map<String, Object?>>[];

  void say(String s) => log?.call(s);

  for (final secure in config.secure) {
    final t = secure ? 'wss' : 'ws';
    final perTransport = <String, Object?>{};
    results[t] = perTransport;

    if (config.scenarios.contains('join')) {
      say('[$t] join: ${config.joinRuns} rooms x ${config.joinSeats - 1} guest joins');
      final r = await measureJoin(config, secure: secure, log: say);
      perTransport['join'] = r.toJson();
      failures.addAll(r.failures.map((f) => '[$t] join: $f'));
      targets.add(_target('join.p95', '$t join latency p95 (connect -> JOIN_ACCEPTED, guest seats)',
          r.guest, kTargetJoinP95Ms, t));
    }
    if (config.scenarios.contains('command')) {
      say('[$t] command: players ${config.commandPlayers}, ${config.commandGames} Joker games each');
      final r = await measureCommands(config, secure: secure, log: say);
      perTransport['command'] = r.toJson();
      failures.addAll(r.failures.map((f) => '[$t] command: $f'));
      targets.add(_target('command.p95', '$t DRAW_CARD round trip p95 (all player counts pooled)',
          r.drawAll, kTargetCommandP95Ms, t));
    }
    if (config.scenarios.contains('resync')) {
      say('[$t] resync: ${config.resyncKills} kills in ${config.resyncPlayers}-seat ${config.resyncGame}');
      final r = await measureResync(config, secure: secure, log: say);
      perTransport['resync'] = r.toJson();
      failures.addAll(r.failures.map((f) => '[$t] resync: $f'));
      targets.add(_target('resync.p95', '$t resync (socket drop -> snapshot applied) p95',
          r.stats, kTargetResyncP95Ms, t));
    }
    if (config.scenarios.contains('memory')) {
      say('[$t] memory: ${config.memoryGames} consecutive ${config.memoryGame} games');
      final r = await measureMemory(config, secure: secure, log: say);
      perTransport['memory'] = r.toJson();
      failures.addAll(r.failures.map((f) => '[$t] memory: $f'));
      final g = r.growthPct;
      targets.add({
        'id': 'memory.growth',
        'description': '$t host RSS: last-quarter median vs first-quarter median growth',
        'targetPct': kMemoryMaxGrowthPct,
        'measuredPct': g == null ? null : double.parse(g.toStringAsFixed(2)),
        'pass': g != null && g <= kMemoryMaxGrowthPct,
        'note': 'Dart VM process RSS on loopback; includes in-process bot clients',
      });
    }
  }

  wall.stop();
  return PerfReport(
    config: config,
    scenarios: results,
    targets: targets,
    failures: failures,
    wallClockMs: wall.elapsedMilliseconds,
    startedAt: started,
  );
}

Map<String, Object?> _target(
  String id,
  String description,
  LatencyStats stats,
  double targetMs,
  String transport,
) {
  final measured = stats.count == 0 ? null : stats.p95;
  return {
    'id': id,
    'description': description,
    'targetMs': targetMs,
    'measuredP95Ms': measured,
    'samples': stats.count,
    'pass': measured != null && measured <= targetMs,
    'note': 'localhost loopback on this Mac ($transport); not a LAN or device number',
  };
}

// ---------------------------------------------------------------- helpers

double _ms(Duration d) => d.inMicroseconds / 1000.0;

/// Least-squares slope of y over x. Returns 0 for fewer than two points.
double linearSlope(List<double> x, List<double> y) {
  if (x.length < 2) return 0;
  final mx = x.reduce((a, b) => a + b) / x.length;
  final my = y.reduce((a, b) => a + b) / y.length;
  var num = 0.0;
  var den = 0.0;
  for (var i = 0; i < x.length; i++) {
    num += (x[i] - mx) * (y[i] - my);
    den += (x[i] - mx) * (x[i] - mx);
  }
  return den == 0 ? 0 : num / den;
}

double median(List<double> v) {
  final s = [...v]..sort();
  final n = s.length;
  if (n == 0) return 0;
  return n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
}

/// Records every command like the default recorder, and additionally keeps
/// the raw DRAW_CARD samples so the DRAW_CARD p95 can be computed exactly.
class DrawRecorder extends LatencyRecorder {
  final List<double> drawMs = [];

  @override
  void command(String type, Duration elapsed) {
    super.command(type, elapsed);
    if (type == 'DRAW_CARD') drawMs.add(_ms(elapsed));
  }
}

/// Checks each client's own private hand after every committed state: no two
/// non-joker cards of the same rank, and at most one joker. The client view
/// carries no card ids and no other players' hands, so cross-player duplicate
/// detection is not possible from here.
class HandGuard {
  final List<StreamSubscription<RoomClientState>> _subs = [];
  int checks = 0;
  final List<String> violations = [];

  void attach(BotPlayer bot) {
    _subs.add(bot.client.state.listen((s) => _check(bot.name, s)));
  }

  void _check(String name, RoomClientState s) {
    final pv = s.privateView;
    if (pv == null) return;
    final hand = (pv['hand'] as List?) ?? const [];
    checks++;
    final ranks = <Object?>{};
    var jokers = 0;
    for (final raw in hand) {
      final c = raw as Map;
      if (c['joker'] == true) {
        jokers++;
        continue;
      }
      if (!ranks.add(c['rank'])) {
        violations.add('$name: duplicate rank ${c['rank']} in own hand');
      }
    }
    if (jokers > 1) violations.add('$name: $jokers jokers in own hand');
  }

  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
  }
}

// ---------------------------------------------------------------- join

class PerfJoin {
  PerfJoin({
    required this.guest,
    required this.hostLoopback,
    required this.runs,
    required this.seats,
    required this.failures,
  });

  final LatencyStats guest;
  final LatencyStats hostLoopback;
  final int runs;
  final int seats;
  final List<String> failures;

  Map<String, Object?> toJson() => {
        'definition':
            'Stopwatch around RoomClient join (connect start -> JOIN_ACCEPTED handled; snapshot included). Guest seats only; host seat reported separately.',
        'runs': runs,
        'seatsPerRoom': seats,
        'guestJoinMs': guest.toJson(),
        'hostLoopbackJoinMs': hostLoopback.toJson(),
        'failures': failures,
      };
}

Future<PerfJoin> measureJoin(PerfConfig config, {required bool secure, void Function(String)? log}) async {
  final guestMs = <double>[];
  final hostMs = <double>[];
  final failures = <String>[];
  for (var run = 1; run <= config.joinRuns; run++) {
    final room = await HostedRoom.open(
      maxPlayers: config.joinSeats,
      config: HostConfig(secure: secure),
      timings: config.timings,
      random: Random(config.seed + run),
    );
    try {
      final hsw = Stopwatch()..start();
      await room.joinHost('host');
      hsw.stop();
      hostMs.add(_ms(hsw.elapsed));
      final invite = room.invite;
      for (var i = 1; i < config.joinSeats; i++) {
        final sw = Stopwatch()..start();
        final bot = await room.joinGuest(invite, 'bot-$i');
        sw.stop();
        guestMs.add(_ms(sw.elapsed));
        if (bot.room == null) failures.add('run $run: guest $i joined without a snapshot');
      }
      final seated = room.host.snapshot.players.length;
      if (seated != config.joinSeats) {
        failures.add('run $run: host lists $seated players, expected ${config.joinSeats}');
      }
    } catch (e) {
      failures.add('run $run: $e');
    } finally {
      await room.dispose();
    }
    log?.call('  join run $run/${config.joinRuns} done');
  }
  return PerfJoin(
    guest: LatencyStats.of(guestMs),
    hostLoopback: LatencyStats.of(hostMs),
    runs: config.joinRuns,
    seats: config.joinSeats,
    failures: failures,
  );
}

// ---------------------------------------------------------------- command

class PerfCommandCount {
  PerfCommandCount({
    required this.players,
    required this.games,
    required this.recorder,
    required this.counters,
    required this.handChecks,
    required this.handViolations,
    required this.snapshotMatches,
    required this.mismatches,
    required this.failures,
  });

  final int players;
  final int games;
  final DrawRecorder recorder;
  final BotCounters counters;
  final int handChecks;
  final List<String> handViolations;
  final int snapshotMatches;
  final List<String> mismatches;
  final List<String> failures;

  Map<String, Object?> toJson() => {
        'players': players,
        'gamesCompleted': games,
        'drawCardMs': LatencyStats.of(recorder.drawMs).toJson(),
        'allGameCommandsMs': recorder.allCommands.toJson(),
        'byType': recorder.byTypeJson(),
        'movesAccepted': counters.movesAccepted,
        'expectedErrors': counters.expected,
        'knownGaps': counters.knownGaps,
        'unexpectedErrors': counters.unexpected,
        'handChecks': handChecks,
        'handViolations': handViolations,
        'snapshotMatches': snapshotMatches,
        'snapshotMismatches': mismatches,
        'failures': failures,
      };
}

class PerfCommand {
  PerfCommand(this.perCount);
  final List<PerfCommandCount> perCount;

  /// DRAW_CARD samples pooled across all player counts.
  LatencyStats get drawAll =>
      LatencyStats.of([for (final c in perCount) ...c.recorder.drawMs]);

  List<String> get failures =>
      [for (final c in perCount) ...c.failures.map((f) => '${c.players}p: $f')];

  Map<String, Object?> toJson() => {
        'definition':
            'GAME_COMMAND sent -> COMMAND_ACK received (accepted or duplicate), recorded by BotPlayer only on success. DRAW_CARD is the target metric.',
        'drawCardPooledMs': drawAll.toJson(),
        'byPlayerCount': {for (final c in perCount) '${c.players}': c.toJson()},
      };
}

Future<PerfCommand> measureCommands(PerfConfig config, {required bool secure, void Function(String)? log}) async {
  final out = <PerfCommandCount>[];
  for (final n in config.commandPlayers) {
    final recorder = DrawRecorder();
    final counters = BotCounters();
    final guard = HandGuard();
    final failures = <String>[];
    final mismatches = <String>[];
    var games = 0;
    var matches = 0;
    HostedRoom? room;
    try {
      room = await HostedRoom.open(
        maxPlayers: n,
        config: HostConfig(secure: secure),
        timings: config.timings,
        recorder: recorder,
        counters: counters,
        random: Random(config.seed + n),
      );
      await room.joinHost('host');
      for (var i = 1; i < n; i++) {
        await room.joinGuest(room.invite, 'bot-$i');
      }
      for (final b in room.allBots) {
        guard.attach(b);
      }
      for (var g = 1; g <= config.commandGames; g++) {
        final r = await room.playGames(gameId: 'joker', games: 1, expectedPlayers: n);
        games += r.gamesPlayed;
        matches += r.snapshotsMatched;
        mismatches.addAll(r.mismatches);
        log?.call('  command ${n}p game $g/${config.commandGames} done');
      }
    } on DirectorStepFailed catch (e) {
      failures.add(e.toString());
    } catch (e) {
      failures.add('$e');
    } finally {
      await guard.dispose();
      await room?.dispose();
    }
    if (games < config.commandGames && failures.isEmpty) {
      failures.add('completed $games of ${config.commandGames} games');
    }
    if (counters.unexpected.isNotEmpty) {
      failures.add('unexpected errors: ${counters.unexpected.length}');
    }
    if (mismatches.isNotEmpty) failures.add('snapshot mismatches: ${mismatches.length}');
    if (guard.violations.isNotEmpty) failures.add('hand violations: ${guard.violations.length}');
    out.add(PerfCommandCount(
      players: n,
      games: games,
      recorder: recorder,
      counters: counters,
      handChecks: guard.checks,
      handViolations: guard.violations,
      snapshotMatches: matches,
      mismatches: mismatches,
      failures: failures,
    ));
  }
  return PerfCommand(out);
}

// ---------------------------------------------------------------- resync

class PerfResync {
  PerfResync({
    required this.samplesMs,
    required this.killsRequested,
    required this.game,
    required this.players,
    required this.gamesPlayed,
    required this.snapshotMatches,
    required this.mismatches,
    required this.unexpectedErrors,
    required this.expectedErrors,
    required this.failures,
  });

  final List<double> samplesMs;
  final Map<String, int> expectedErrors;
  final int killsRequested;
  final String game;
  final int players;
  final int gamesPlayed;
  final int snapshotMatches;
  final List<String> mismatches;
  final List<String> unexpectedErrors;
  final List<String> failures;

  LatencyStats get stats => LatencyStats.of(samplesMs);

  Map<String, Object?> toJson() => {
        'definition':
            'BotPlayer.dropLink() (client socket closed) -> RoomClient state shows reconnecting, then connected with a room snapshot applied (RECONNECT_ACCEPTED). Includes client backoff.',
        'game': game,
        'players': players,
        'killsRequested': killsRequested,
        'killsMeasured': samplesMs.length,
        'gamesPlayed': gamesPlayed,
        'snapshotMatches': snapshotMatches,
        'snapshotMismatches': mismatches,
        'unexpectedErrors': unexpectedErrors,
        'expectedErrors': expectedErrors,
        'resyncMs': stats.toJson(),
        'samplesMs': [for (final s in samplesMs) double.parse(s.toStringAsFixed(2))],
        'failures': failures,
      };
}

Future<PerfResync> measureResync(PerfConfig config, {required bool secure, void Function(String)? log}) async {
  final recorder = LatencyRecorder();
  final counters = BotCounters();
  final failures = <String>[];
  final samples = <double>[];
  final mismatches = <String>[];
  var gamesPlayed = 0;
  var matches = 0;
  HostedRoom? room;
  try {
    room = await HostedRoom.open(
      maxPlayers: config.resyncPlayers,
      config: HostConfig(secure: secure),
      timings: config.timings,
      recorder: recorder,
      counters: counters,
      random: Random(config.seed + 101),
    );
    await room.joinHost('host');
    for (var i = 1; i < config.resyncPlayers; i++) {
      await room.joinGuest(room.invite, 'bot-$i');
    }
    final r = room;

    // Kill schedule: once in game and `resyncGap` more accepted moves have
    // happened since the last kill, drop one guest (rotating) and time its
    // recovery. One kill in flight at a time.
    var fired = 0;
    var nextAt = counters.movesAccepted + config.resyncGap;
    var pending = false;
    final timer = Timer.periodic(const Duration(milliseconds: 5), (_) {
      if (pending || fired >= config.resyncKills) return;
      if (r.host.snapshot.phase != RoomPhase.inGame) return;
      if (counters.movesAccepted < nextAt) return;
      final victim = r.guests[fired % r.guests.length];
      fired++;
      nextAt = counters.movesAccepted + config.resyncGap;
      pending = true;
      final killNo = fired;
      final sw = Stopwatch()..start();
      var sawDrop = false;
      StreamSubscription<RoomClientState>? sub;
      final deadline = Timer(const Duration(seconds: 30), () {
        if (!pending) return;
        failures.add('kill $killNo (${victim.name}): no reconnect within 30 s');
        pending = false;
        sub?.cancel();
      });
      sub = victim.client.state.listen((s) {
        if (s.status == ConnectionStatus.reconnecting) sawDrop = true;
        if (sawDrop && s.status == ConnectionStatus.connected && s.room != null) {
          sw.stop();
          samples.add(_ms(sw.elapsed));
          log?.call('  kill $killNo (${victim.name}): resync ${_ms(sw.elapsed).toStringAsFixed(1)} ms');
          deadline.cancel();
          pending = false;
          sub?.cancel();
        }
      });
      unawaited(victim.dropLink());
    });

    try {
      while (fired < config.resyncKills && gamesPlayed < config.resyncKills + 2) {
        final g = await r.playGames(gameId: config.resyncGame, games: 1, expectedPlayers: config.resyncPlayers);
        gamesPlayed += g.gamesPlayed;
        matches += g.snapshotsMatched;
        mismatches.addAll(g.mismatches);
      }
      // Let a kill that is still reconnecting finish (or time out).
      final until = DateTime.now().add(const Duration(seconds: 35));
      while (pending && DateTime.now().isBefore(until)) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    } finally {
      timer.cancel();
    }
    if (fired < config.resyncKills) {
      failures.add('fired $fired of ${config.resyncKills} kills');
    }
    if (samples.length != fired) {
      failures.add('${fired - samples.length} kill(s) did not reconnect');
    }
  } on DirectorStepFailed catch (e) {
    failures.add(e.toString());
  } catch (e) {
    failures.add('$e');
  } finally {
    await room?.dispose();
  }
  if (mismatches.isNotEmpty) failures.add('snapshot mismatches: ${mismatches.length}');
  if (counters.unexpected.isNotEmpty) {
    failures.add('unexpected errors: ${counters.unexpected.length}');
  }
  return PerfResync(
    samplesMs: samples,
    killsRequested: config.resyncKills,
    game: config.resyncGame,
    players: config.resyncPlayers,
    gamesPlayed: gamesPlayed,
    snapshotMatches: matches,
    mismatches: mismatches,
    expectedErrors: Map.of(counters.expected),
    unexpectedErrors: counters.unexpected,
    failures: failures,
  );
}

// ---------------------------------------------------------------- memory

class PerfMemory {
  PerfMemory({
    required this.samplesBytes,
    required this.games,
    required this.game,
    required this.players,
    required this.snapshotMatches,
    required this.mismatches,
    required this.unexpectedErrors,
    required this.failures,
    required this.wallMs,
  });

  /// Index 0 = after room setup, before any game; index g = after game g.
  final List<int> samplesBytes;
  final int games;
  final String game;
  final int players;
  final int snapshotMatches;
  final List<String> mismatches;
  final List<String> unexpectedErrors;
  final List<String> failures;
  final int wallMs;

  /// Percent growth of the last-quarter median over the first-quarter median.
  double? get growthPct {
    final n = samplesBytes.length;
    if (n < 8) return null;
    final q = n ~/ 4;
    final first = median([for (final b in samplesBytes.take(q)) b.toDouble()]);
    final last = median([for (final b in samplesBytes.skip(n - q)) b.toDouble()]);
    if (first == 0) return null;
    return (last - first) / first * 100;
  }

  Map<String, Object?> toJson() {
    final n = samplesBytes.length;
    final xs = [for (var i = 0; i < n; i++) i.toDouble()];
    final ys = [for (final b in samplesBytes) b.toDouble()];
    final slope = linearSlope(xs, ys);
    final q = n ~/ 4;
    double kib(num b) => double.parse((b / 1024).toStringAsFixed(1));
    final g = growthPct;
    return {
      'definition':
          'ProcessInfo.currentRss sampled after setup and after each consecutive game in one room. Host and in-process bot clients share this process.',
      'game': game,
      'players': players,
      'gamesCompleted': games,
      'samples': n,
      'rssStartKiB': kib(samplesBytes.first),
      'rssEndKiB': kib(samplesBytes.last),
      'rssMinKiB': kib(samplesBytes.reduce(min)),
      'rssMaxKiB': kib(samplesBytes.reduce(max)),
      'slopeKiBPerGame': double.parse((slope / 1024).toStringAsFixed(3)),
      'slopeFittedOverRunKiB': kib(slope * (n - 1)),
      'firstQuarterMedianKiB':
          q == 0 ? null : kib(median([for (final b in samplesBytes.take(q)) b.toDouble()])),
      'lastQuarterMedianKiB':
          q == 0 ? null : kib(median([for (final b in samplesBytes.skip(n - q)) b.toDouble()])),
      'growthPct': g == null ? null : double.parse(g.toStringAsFixed(2)),
      'snapshotMatches': snapshotMatches,
      'snapshotMismatches': mismatches,
      'unexpectedErrors': unexpectedErrors,
      'wallMs': wallMs,
      'failures': failures,
    };
  }
}

Future<PerfMemory> measureMemory(PerfConfig config, {required bool secure, void Function(String)? log}) async {
  final counters = BotCounters();
  final failures = <String>[];
  final samples = <int>[];
  final mismatches = <String>[];
  var matches = 0;
  var games = 0;
  final wall = Stopwatch()..start();
  HostedRoom? room;
  try {
    room = await HostedRoom.open(
      maxPlayers: config.memoryPlayers,
      config: HostConfig(secure: secure),
      timings: config.timings,
      counters: counters,
      random: Random(config.seed + 202),
    );
    await room.joinHost('host');
    for (var i = 1; i < config.memoryPlayers; i++) {
      await room.joinGuest(room.invite, 'bot-$i');
    }
    samples.add(ProcessInfo.currentRss);
    for (var g = 1; g <= config.memoryGames; g++) {
      final r = await room.playGames(
        gameId: config.memoryGame,
        games: 1,
        expectedPlayers: config.memoryPlayers,
      );
      games += r.gamesPlayed;
      matches += r.snapshotsMatched;
      mismatches.addAll(r.mismatches);
      samples.add(ProcessInfo.currentRss);
      if (g % 20 == 0 || g == config.memoryGames) {
        log?.call('  memory game $g/${config.memoryGames} rss ${(samples.last / 1048576).toStringAsFixed(1)} MiB');
      }
    }
  } on DirectorStepFailed catch (e) {
    failures.add(e.toString());
  } catch (e) {
    failures.add('$e');
  } finally {
    await room?.dispose();
  }
  wall.stop();
  if (games < config.memoryGames && failures.isEmpty) {
    failures.add('completed $games of ${config.memoryGames} games');
  }
  if (mismatches.isNotEmpty) failures.add('snapshot mismatches: ${mismatches.length}');
  if (counters.unexpected.isNotEmpty) {
    failures.add('unexpected errors: ${counters.unexpected.length}');
  }
  return PerfMemory(
    samplesBytes: samples,
    games: games,
    game: config.memoryGame,
    players: config.memoryPlayers,
    snapshotMatches: matches,
    mismatches: mismatches,
    unexpectedErrors: counters.unexpected,
    failures: failures,
    wallMs: wall.elapsedMilliseconds,
  );
}
