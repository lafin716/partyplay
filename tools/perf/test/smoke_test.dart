import 'package:perf_tool/perf_tool.dart';
import 'package:test/test.dart';

void main() {
  group('parsePerfArgs', () {
    test('defaults match the documented full run', () {
      final c = parsePerfArgs(const []);
      expect(c.joinRuns, 20);
      expect(c.joinSeats, 8);
      expect(c.commandPlayers, [2, 4, 8]);
      expect(c.resyncKills, 10);
      expect(c.memoryGames, 200);
      expect(c.memoryGame, 'countdown');
      expect(c.secure, [false]);
      expect(c.fastTimings, isFalse);
    });

    test('transport both expands to ws then wss', () {
      expect(parsePerfArgs(const ['--transport', 'both']).secure, [false, true]);
    });

    test('rejects bad values with a usage error', () {
      expect(() => parsePerfArgs(const ['--join-seats', '9']), throwsA(isA<PerfUsageError>()));
      expect(() => parsePerfArgs(const ['--transport', 'udp']), throwsA(isA<PerfUsageError>()));
      expect(() => parsePerfArgs(const ['--scenario', 'nope']), throwsA(isA<PerfUsageError>()));
      expect(() => parsePerfArgs(const ['--bogus']), throwsA(isA<PerfUsageError>()));
    });
  });

  group('linearSlope and median', () {
    test('slope of an exact line', () {
      expect(linearSlope([0, 1, 2, 3], [5, 7, 9, 11]), closeTo(2, 1e-9));
    });
    test('flat series has zero slope', () {
      expect(linearSlope([0, 1, 2], [4, 4, 4]), 0);
    });
    test('median of even and odd lengths', () {
      expect(median([3, 1, 2]), 2);
      expect(median([4, 1, 3, 2]), 2.5);
    });
  });

  group('loopback smoke (fast timings, small counts)', () {
    test('join: 2 rooms x 3 seats', () async {
      final report = await runPerf(
        const PerfConfig(
          scenarios: {'join'},
          joinRuns: 2,
          joinSeats: 3,
          fastTimings: true,
        ),
      );
      expect(report.failures, isEmpty, reason: report.failures.join('\n'));
      final join = (report.scenarios['ws'] as Map)['join'] as Map;
      expect(join['runs'], 2);
    }, timeout: const Timeout(Duration(minutes: 2)));

    test('resync: 2 Joker kills in a 2-seat room', () async {
      final report = await runPerf(
        const PerfConfig(
          scenarios: {'resync'},
          resyncPlayers: 2,
          resyncGame: 'joker',
          resyncKills: 2,
          resyncGap: 2,
          fastTimings: true,
        ),
      );
      expect(report.failures, isEmpty, reason: report.failures.join('\n'));
    }, timeout: const Timeout(Duration(minutes: 5)));

    test('memory: 8 consecutive countdown games produce a growth figure', () async {
      final report = await runPerf(
        const PerfConfig(
          scenarios: {'memory'},
          memoryGames: 8,
          memoryPlayers: 2,
          fastTimings: true,
        ),
      );
      expect(report.failures, isEmpty, reason: report.failures.join('\n'));
      final mem = (report.scenarios['ws'] as Map)['memory'] as Map;
      expect(mem['samples'], 9);
      expect(mem['growthPct'], isNotNull);
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('command: one 2-seat Joker game gets DRAW_CARD samples', () async {
      final report = await runPerf(
        const PerfConfig(
          scenarios: {'command'},
          commandPlayers: [2],
          commandGames: 1,
          fastTimings: true,
        ),
      );
      expect(report.failures, isEmpty, reason: report.failures.join('\n'));
      final cmd = (report.scenarios['ws'] as Map)['command'] as Map;
      final draw = cmd['drawCardPooledMs'] as Map;
      expect(draw['count'], greaterThan(0));
    }, timeout: const Timeout(Duration(minutes: 4)));
  });
}
