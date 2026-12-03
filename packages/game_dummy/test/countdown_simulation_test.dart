import 'package:game_dummy/game_dummy.dart';
import 'package:test/test.dart';

void main() {
  test('300 seeded games with noise all complete and pass invariants', () {
    final report = runCountdownSimulations(games: 300, seed: 1);
    expect(report.games, 300);
    expect(report.totalNoiseRejected, greaterThan(0));
    for (var n = 2; n <= 8; n++) {
      expect(report.gamesByPlayerCount[n], greaterThan(0),
          reason: 'player count $n not exercised');
      expect(report.averageTakes(n), greaterThanOrEqualTo(21 / 3));
    }
  });

  test('a seeded game is reproducible', () {
    final a = simulateCountdownGame(seed: 42, playerCount: 4);
    final b = simulateCountdownGame(seed: 42, playerCount: 4);
    expect(a.takes, b.takes);
    expect(a.loserId, b.loserId);
    expect(a.ranking, b.ranking);
  });

  test('takes are between 7 and 21 per game', () {
    // Each take is 1..3 and the counter starts at 21, so 7..21 takes.
    for (var seed = 0; seed < 200; seed++) {
      final r = simulateCountdownGame(seed: seed, playerCount: 2 + seed % 7,
          noise: false);
      expect(r.takes, inInclusiveRange(7, 21), reason: 'seed $seed');
      expect(r.ranking.last, r.loserId);
    }
  });

  test('no-noise run refuses nothing', () {
    final report = runCountdownSimulations(games: 50, seed: 9, noise: false);
    expect(report.totalNoiseRejected, 0);
  });

  test('player counts outside 2..8 are rejected', () {
    expect(() => simulateCountdownGame(seed: 1, playerCount: 1),
        throwsArgumentError);
    expect(() => simulateCountdownGame(seed: 1, playerCount: 9),
        throwsArgumentError);
  });
}
