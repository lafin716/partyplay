import 'dart:convert';
import 'dart:io';

import 'measure.dart';

const String kPerfUsage = '''
PartyPlay perf measurement (localhost loopback, RoomHost + RoomClient over real ws/wss)

Usage:
  dart run tools/perf/bin/perf.dart [options]
  dart run tools/perf/bin/perf.dart --help

Scenarios (--scenario, comma list; default: all):
  join     Connect start -> JOIN_ACCEPTED (snapshot included) per guest seat.
  command  GAME_COMMAND DRAW_CARD -> COMMAND_ACK round trip over full Joker games.
  resync   Socket killed mid-game -> RECONNECT_ACCEPTED + snapshot applied.
  memory   ProcessInfo.currentRss sampled after each of N consecutive games.

Options:
  --transport ws|wss|both   Transport for join/command/resync and memory (default ws).
  --join-runs N             Rooms opened for the join scenario (default 20).
  --join-seats N            Seats per room incl. host, 2..8 (default 8).
  --command-players LIST    Player counts for command RTT, e.g. 2,4,8 (default 2,4,8).
  --command-games N         Full Joker games per player count (default 2).
  --resync-players N        Seats for the resync scenario, 2..8 (default 4).
  --resync-game joker|countdown  Game used for resync kills (default joker).
  --resync-kills N          Socket kills to measure (default 10).
  --resync-gap N            Accepted moves between kills (default 3).
  --memory-games N          Consecutive games in one room (default 200).
  --memory-game joker|countdown  Game for the memory soak (default countdown; joker
                            takes ~45 s per game because of the 900 ms draw lock).
  --memory-players N        Seats for the memory soak, 2..8 (default 4).
  --fast-timings            Use test-shaped RoomTimings (tickInterval 100 ms, etc.).
                            Default is the production RoomTimings() defaults.
  --json FILE               Also write the JSON report to FILE.
  --help, -h                Show this help.

Output: JSON (schema partyplay.perf/1) on stdout. Progress goes to stderr.
Exit codes: 0 correctness checks passed, 1 a correctness check failed (see
"failures"), 2 usage error. Performance targets are reported in "targets"
with pass/fail and do not change the exit code.

Numbers are localhost loopback measurements on the machine that runs this
tool. They are not LAN or device numbers.
''';

/// Usage error (bad flag, bad value).
class PerfUsageError implements Exception {
  PerfUsageError(this.message);
  final String message;
  @override
  String toString() => message;
}

const Set<String> _valueFlags = {
  'scenario',
  'transport',
  'join-runs',
  'join-seats',
  'command-players',
  'command-games',
  'resync-players',
  'resync-game',
  'resync-kills',
  'resync-gap',
  'memory-games',
  'memory-game',
  'memory-players',
  'json',
};

const Set<String> _boolFlags = {'fast-timings', 'help'};

/// Parses argv into a [PerfConfig]. Throws [PerfUsageError] on bad input.
PerfConfig parsePerfArgs(List<String> argv, {void Function(String)? onHelp}) {
  final values = <String, String>{};
  final flags = <String>{};
  for (var i = 0; i < argv.length; i++) {
    final a = argv[i];
    if (a == '-h') {
      flags.add('help');
      continue;
    }
    if (!a.startsWith('--')) throw PerfUsageError('unexpected argument "$a"');
    final key = a.substring(2);
    if (_boolFlags.contains(key)) {
      flags.add(key);
    } else if (_valueFlags.contains(key)) {
      if (i + 1 >= argv.length) throw PerfUsageError('--$key needs a value');
      values[key] = argv[++i];
    } else {
      throw PerfUsageError('unknown option --$key');
    }
  }
  if (flags.contains('help')) {
    throw _HelpRequested();
  }

  final scenarioArg = values['scenario'] ?? 'join,command,resync,memory';
  final scenarios = scenarioArg.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
  const allowedScenarios = {'join', 'command', 'resync', 'memory'};
  for (final s in scenarios) {
    if (!allowedScenarios.contains(s)) throw PerfUsageError('unknown scenario "$s"');
  }

  final transportArg = values['transport'] ?? 'ws';
  final List<bool> secure;
  switch (transportArg) {
    case 'ws':
      secure = [false];
    case 'wss':
      secure = [true];
    case 'both':
      secure = [false, true];
    default:
      throw PerfUsageError('--transport must be ws, wss or both');
  }

  final commandPlayers = _intList(values['command-players'] ?? '2,4,8', 'command-players');
  for (final n in commandPlayers) {
    _checkSeats(n, 'command-players');
  }

  final config = PerfConfig(
    scenarios: scenarios,
    secure: secure,
    joinRuns: _int(values['join-runs'] ?? '20', 'join-runs', min: 1),
    joinSeats: _int(values['join-seats'] ?? '8', 'join-seats', min: 2, max: 8),
    commandPlayers: commandPlayers,
    commandGames: _int(values['command-games'] ?? '2', 'command-games', min: 1),
    resyncPlayers: _int(values['resync-players'] ?? '4', 'resync-players', min: 2, max: 8),
    resyncGame: _game(values['resync-game'] ?? 'joker', 'resync-game'),
    resyncKills: _int(values['resync-kills'] ?? '10', 'resync-kills', min: 1),
    resyncGap: _int(values['resync-gap'] ?? '3', 'resync-gap', min: 1),
    memoryGames: _int(values['memory-games'] ?? '200', 'memory-games', min: 4),
    memoryGame: _game(values['memory-game'] ?? 'countdown', 'memory-game'),
    memoryPlayers: _int(values['memory-players'] ?? '4', 'memory-players', min: 2, max: 8),
    fastTimings: flags.contains('fast-timings'),
    jsonPath: values['json'],
  );
  return config;
}

class _HelpRequested implements Exception {}

/// Entry point used by bin/perf.dart. Returns the process exit code.
Future<int> runPerfCli(List<String> argv) async {
  final PerfConfig config;
  try {
    config = parsePerfArgs(argv);
  } on _HelpRequested {
    stdout.write(kPerfUsage);
    return 0;
  } on PerfUsageError catch (e) {
    stderr.writeln('perf: ${e.message}');
    stderr.writeln('Run with --help for usage.');
    return 2;
  }

  void progress(String line) => stderr.writeln(line);
  final report = await runPerf(config, log: progress);
  final text = const JsonEncoder.withIndent('  ').convert(report.toJson());
  stdout.writeln(text);
  final path = config.jsonPath;
  if (path != null) {
    await File(path).writeAsString('$text\n');
    progress('wrote $path');
  }
  return report.passed ? 0 : 1;
}

int _int(String raw, String name, {int min = 0, int? max}) {
  final v = int.tryParse(raw);
  if (v == null) throw PerfUsageError('--$name must be an integer, got "$raw"');
  if (v < min || (max != null && v > max)) {
    throw PerfUsageError('--$name must be ${max == null ? '>= $min' : '$min..$max'}, got $v');
  }
  return v;
}

List<int> _intList(String raw, String name) {
  final parts = raw.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty);
  final out = <int>[];
  for (final p in parts) {
    final v = int.tryParse(p);
    if (v == null) throw PerfUsageError('--$name must be a comma list of integers');
    out.add(v);
  }
  if (out.isEmpty) throw PerfUsageError('--$name must not be empty');
  return out;
}

void _checkSeats(int n, String name) {
  if (n < 2 || n > 8) throw PerfUsageError('--$name values must be 2..8, got $n');
}

String _game(String raw, String name) {
  if (raw != 'joker' && raw != 'countdown') {
    throw PerfUsageError('--$name must be joker or countdown, got "$raw"');
  }
  return raw;
}

/// Used by tests to confirm the JSON encoder handles the report shape.
String encodePerfReport(PerfReport report) =>
    const JsonEncoder.withIndent('  ').convert(report.toJson());
