import 'package:bot_cli/bot_cli.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('2p Joker over ws: full game, snapshots match host', () async {
    final r = await runSim(
      SimConfig(players: 2, games: 1, game: 'joker', timings: fastTimings()),
      randomSeed: 2,
    );
    expectPassing(r);
    expect(r.commands.count, greaterThan(0));
  }, timeout: const Timeout(Duration(seconds: 90)));
}
