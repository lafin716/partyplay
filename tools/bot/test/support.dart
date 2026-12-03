import 'package:bot_cli/bot_cli.dart';
import 'package:test/test.dart';

/// Asserts a sim run completed every game with matching snapshots and no
/// unexpected errors. Known gaps and expected errors are allowed.
void expectPassing(SimReport r) {
  expect(r.failures, isEmpty, reason: 'failures: ${r.failures}');
  expect(r.snapshotMismatches, isEmpty, reason: 'snapshot mismatches');
  expect(r.counters.unexpected, isEmpty, reason: 'unexpected errors');
  expect(r.gamesCompleted, r.config.games);
  expect(r.snapshotMatches, r.config.games);
}
