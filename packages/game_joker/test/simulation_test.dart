import 'package:game_joker/game_joker.dart';
import 'package:test/test.dart';

void main() {
  test('10,000 complete bot games through GameSession pass all checks', () {
    final report = runJokerSimulations(games: 10000, seed: 1);
    expect(report.games, 10000);
    expect(report.gamesByPlayerCount.keys.toList()..sort(), [2, 3, 4, 5, 6, 7, 8]);
    expect(report.totalShuffles, greaterThan(0));
    expect(report.totalNoiseRejected, greaterThan(0));
    for (var n = 2; n <= 8; n++) {
      expect(report.averageDraws(n), greaterThan(0), reason: 'players=$n');
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a simulated game is reproducible from its seed', () {
    final a = simulateJokerGame(seed: 42, playerCount: 5, startingPlayer: JokerStartingPlayer.random);
    final b = simulateJokerGame(seed: 42, playerCount: 5, startingPlayer: JokerStartingPlayer.random);
    expect(a.draws, b.draws);
    expect(a.ranking, b.ranking);
    expect(a.shuffles, b.shuffles);
  });

  test('simulation without noise still completes every game', () {
    final report = runJokerSimulations(games: 300, seed: 5, noise: false);
    expect(report.games, 300);
    expect(report.totalNoiseRejected, 0);
  });

  test('player counts outside 2..8 are refused', () {
    expect(() => simulateJokerGame(seed: 1, playerCount: 1), throwsArgumentError);
    expect(() => simulateJokerGame(seed: 1, playerCount: 9), throwsArgumentError);
  });
}
