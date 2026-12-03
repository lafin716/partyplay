import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_websocket/transport_websocket.dart';

import 'bot_player.dart';
import 'hosted_room.dart';
import 'sim.dart';
import 'stats.dart';

const String kUsage = '''
PartyPlay bot CLI (headless players for LAN rooms)

Usage:
  dart run tools/bot/bin/bot.dart host --players N [--game joker|countdown] [--tls] [--port P]
  dart run tools/bot/bin/bot.dart join --invite '<partyplay://join?...>' [--name X]
  dart run tools/bot/bin/bot.dart sim --players 2..8 --games K [--game joker|countdown] [--tls] [--json FILE]
  dart run tools/bot/bin/bot.dart --help

Commands:
  host   Start a RoomHost on the LAN. The host's own bot joins over loopback
         with hostSecret. --players counts all seats including the host.
         Prints the invite with secrets masked, then plays games forever.
  join   Join an invite as a bot (ws, or wss with the pinned fingerprint from
         the invite). Plays random legal moves, ACKs results, reconnects on drop.
  sim    In-process host plus N-1 bot clients over loopback sockets. Plays K
         full games back to back and checks snapshot parity. Prints JSON.

Exit codes: 0 success, 1 run failed (see failures in JSON), 2 usage error.
Secrets (joinToken, hostSecret, reconnectToken) are masked in all output.
''';

/// Parsed flags. Options are `--key value` or `--flag`. Positional args are
/// rejected so that typos fail loudly.
class Args {
  Args._(this.command, this._values, this._flags);

  final String command;
  final Map<String, String> _values;
  final Set<String> _flags;

  static Args parse(List<String> argv) {
    if (argv.isEmpty || argv.first == '--help' || argv.first == '-h' || argv.first == 'help') {
      return Args._('help', {}, {});
    }
    final command = argv.first;
    const valueOpts = {'players', 'games', 'game', 'port', 'invite', 'name', 'json'};
    const flagOpts = {'tls', 'help'};
    final values = <String, String>{};
    final flags = <String>{};
    for (var i = 1; i < argv.length; i++) {
      final a = argv[i];
      if (!a.startsWith('--')) {
        throw UsageError('unexpected argument "$a"');
      }
      final key = a.substring(2);
      if (flagOpts.contains(key)) {
        flags.add(key);
      } else if (valueOpts.contains(key)) {
        if (i + 1 >= argv.length) throw UsageError('--$key needs a value');
        values[key] = argv[++i];
      } else {
        throw UsageError('unknown option --$key');
      }
    }
    return Args._(command, values, flags);
  }

  bool flag(String name) => _flags.contains(name);
  String? str(String name) => _values[name];

  int intOr(String name, int fallback) {
    final v = _values[name];
    if (v == null) return fallback;
    final n = int.tryParse(v);
    if (n == null) throw UsageError('--$name must be an integer, got "$v"');
    return n;
  }
}

class UsageError implements Exception {
  UsageError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Entry point used by bin/bot.dart. Returns the process exit code.
Future<int> runCli(List<String> argv, {IOSink? out, IOSink? err}) async {
  final stdoutSink = out ?? stdout;
  final stderrSink = err ?? stderr;
  final Args args;
  try {
    args = Args.parse(argv);
  } on UsageError catch (e) {
    stderrSink.writeln('error: ${e.message}\n$kUsage');
    return 2;
  }
  try {
    switch (args.command) {
      case 'help':
        stdoutSink.write(kUsage);
        return 0;
      case 'sim':
        return await _cmdSim(args, stdoutSink, stderrSink);
      case 'host':
        return await _cmdHost(args, stdoutSink, stderrSink);
      case 'join':
        return await _cmdJoin(args, stdoutSink, stderrSink);
      default:
        stderrSink.writeln('error: unknown command "${args.command}"\n$kUsage');
        return 2;
    }
  } on UsageError catch (e) {
    stderrSink.writeln('error: ${e.message}\n$kUsage');
    return 2;
  } on ArgumentError catch (e) {
    stderrSink.writeln('error: ${e.message}');
    return 2;
  }
}

Future<int> _cmdSim(Args args, IOSink out, IOSink err) async {
  final cfg = SimConfig(
    players: args.intOr('players', 4),
    games: args.intOr('games', 1),
    game: args.str('game') ?? 'joker',
    tls: args.flag('tls'),
  );
  final report = await runSim(
    cfg,
    log: (line) => err.writeln(line),
  );
  final json = report.toJsonString();
  final jsonPath = args.str('json');
  if (jsonPath != null) {
    File(jsonPath).writeAsStringSync('$json\n');
    err.writeln('sim: wrote $jsonPath');
  }
  out.writeln(json);
  return report.passed ? 0 : 1;
}

Future<int> _cmdHost(Args args, IOSink out, IOSink err) async {
  final players = args.intOr('players', 2);
  if (players < 2 || players > 8) throw UsageError('--players must be 2..8');
  final game = args.str('game') ?? 'joker';
  if (game != 'joker' && game != 'countdown') {
    throw UsageError('--game must be joker or countdown');
  }
  final config = HostConfig(port: args.intOr('port', 0), secure: args.flag('tls'));
  final room = await HostedRoom.open(
    maxPlayers: players,
    config: config,
    log: (l) => err.writeln(l),
  );
  final inv = room.invite;
  // stdout carries the usable invite (a guest needs the full join token).
  // Log lines use the masked form.
  out.writeln('invite: ${inv.toUri()}');
  err.writeln('invite (masked): ${maskedInvite(inv)}');
  out.writeln('waiting for ${players - 1} guest(s); host bot joins over loopback');
  await room.joinHost('host');

  final done = Completer<void>();
  ProcessSignal.sigint.watch().listen((_) {
    if (!done.isCompleted) done.complete();
  });
  // Plays until SIGINT. Guests are remote processes that join with the
  // printed invite; they auto-ready and claim seats (see BotPlayer.autoLobby).
  unawaited(() async {
    var g = 0;
    while (!done.isCompleted) {
      // (Re)wait for a full table: guests may leave between games.
      await HostedRoom.waitFor(
        () => room.host.snapshot.players.length == players,
        what: '$players players in the lobby',
        timeout: const Duration(days: 1),
      );
      g++;
      err.writeln('host: starting game $g ($game)');
      try {
        final r = await room.playGames(
            gameId: game,
            games: 1,
            expectedPlayers: players,
            // Remote guests may be people/app UIs: give them time to tap.
            lobbyTimeout: const Duration(minutes: 10));
        err.writeln(
            'host: game $g done, snapshot matches ${r.snapshotsMatched}/1');
        if (r.mismatches.isNotEmpty) err.writeln('host: mismatch ${r.mismatches}');
      } on Object catch (e) {
        // A guest left or stalled: keep the room open and wait again.
        err.writeln('host: game $g not played: $e');
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }
  }());
  await done.future;
  await room.dispose();
  return 0;
}

Future<int> _cmdJoin(Args args, IOSink out, IOSink err) async {
  final raw = args.str('invite');
  if (raw == null) throw UsageError('--invite is required');
  final invite = RoomInvite.parse(raw);
  final name = args.str('name') ?? 'bot';
  final recorder = LatencyRecorder();
  final counters = BotCounters();
  final bot = BotPlayer(
    name: name,
    transport: LanWebSocketClientTransport(),
    timings: const RoomTimings(),
    recorder: recorder,
    counters: counters,
    random: Random(),
    autoLobby: true,
    log: (l) => err.writeln(l),
  );
  await bot.join(invite);
  out.writeln('joined as ${bot.playerId ?? '?'} ($name)');
  final done = Completer<void>();
  ProcessSignal.sigint.watch().listen((_) {
    if (!done.isCompleted) done.complete();
  });
  await done.future;
  await bot.dispose();
  return 0;
}

/// Invite URI with the join token reduced to a 4-character prefix, for logs.
String maskedInvite(RoomInvite inv) {
  final u = inv.toUri();
  final q = Map<String, String>.of(u.queryParameters);
  q['t'] = LogMask.token(q['t']);
  return u.replace(queryParameters: q).toString();
}
