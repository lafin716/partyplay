// Runs bot-played Joker games through GameSession and prints statistics.
//
// Usage: dart run bin/simulate.dart [--games N] [--seed S] [--no-noise]
import 'dart:io';

import 'package:game_joker/game_joker.dart';

void main(List<String> args) {
  var games = 10000;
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
      case '-h':
        stdout.writeln('Usage: dart run bin/simulate.dart [--games N] [--seed S] [--no-noise]');
        return;
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exit(64);
    }
  }

  final watch = Stopwatch()..start();
  final report = runJokerSimulations(games: games, seed: seed, noise: noise);
  watch.stop();

  stdout.writeln('Joker simulation: games=${report.games} seed=$seed noise=$noise');
  stdout.writeln('runtime: ${watch.elapsedMilliseconds} ms');
  stdout.writeln('noise commands refused: ${report.totalNoiseRejected}');
  stdout.writeln('shuffles: ${report.totalShuffles}');
  stdout.writeln('players | games | avg draws | min | max');
  for (final n in report.gamesByPlayerCount.keys.toList()..sort()) {
    stdout.writeln(
      '${n.toString().padLeft(7)} | ${report.gamesByPlayerCount[n].toString().padLeft(5)} | '
      '${report.averageDraws(n).toStringAsFixed(2).padLeft(9)} | '
      '${report.minDrawsByPlayerCount[n].toString().padLeft(3)} | '
      '${report.maxDrawsByPlayerCount[n].toString().padLeft(3)}',
    );
  }
}
