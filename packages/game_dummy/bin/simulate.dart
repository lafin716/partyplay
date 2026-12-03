import 'dart:io';

import 'package:game_dummy/game_dummy.dart';

void main(List<String> args) {
  var games = 500;
  var seed = 1;
  var noise = true;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--games':
        games = int.parse(args[++i]);
      case '--seed':
        seed = int.parse(args[++i]);
      case '--no-noise':
        noise = false;
      case '--help':
        stdout.writeln('Usage: dart run bin/simulate.dart '
            '[--games N] [--seed S] [--no-noise]');
        return;
      default:
        stderr.writeln('unknown argument: ${args[i]}');
        exitCode = 64;
        return;
    }
  }
  final sw = Stopwatch()..start();
  final report = runCountdownSimulations(games: games, seed: seed, noise: noise);
  sw.stop();
  stdout.writeln('games: ${report.games}  seed: $seed  noise: $noise');
  stdout.writeln('runtime: ${sw.elapsedMilliseconds} ms');
  stdout.writeln('noise refusals: ${report.totalNoiseRejected}');
  for (final n in report.gamesByPlayerCount.keys.toList()..sort()) {
    stdout.writeln('  $n players: ${report.gamesByPlayerCount[n]} games, '
        'avg takes ${report.averageTakes(n).toStringAsFixed(2)}');
  }
}
