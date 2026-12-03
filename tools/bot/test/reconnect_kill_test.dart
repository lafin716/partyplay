import 'package:bot_cli/bot_cli.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  test('mid-game socket kill: client reconnects and the game completes', () async {
    final r = await runSim(
      SimConfig(
        players: 3,
        games: 1,
        game: 'countdown',
        timings: fastTimings(),
        kill: const KillPlan(guestIndex: 0, afterAcceptedMoves: 2),
      ),
      randomSeed: 5,
    );
    expectPassing(r);
    expect(r.kills, 1, reason: 'the kill plan must actually fire');
  }, timeout: const Timeout(Duration(seconds: 90)));
}
