import 'dart:convert';

import 'package:game_core/game_core.dart';
import 'package:game_dummy/game_dummy.dart';
import 'package:test/test.dart';

import 'support_fixtures.dart';

GameCommand take(String playerId, String? turnId, int amount,
        {String id = 'c'}) =>
    GameCommand(
      commandId: id,
      playerId: playerId,
      type: 'TAKE',
      turnId: turnId,
      data: {'amount': amount},
    );

CountdownState stateWith({
  required int counter,
  required int current,
  int n = 3,
  int turn = 1,
  String? loser,
}) =>
    CountdownState(
      players: players(n),
      counter: counter,
      currentIndex: loser == null ? current : -1,
      turnNumber: turn,
      loserId: loser,
    );

void main() {
  final engine = CountdownEngine();

  group('definition and module', () {
    test('metadata', () {
      expect(countdownDefinition.gameId, 'countdown');
      expect(countdownDefinition.minPlayers, 2);
      expect(countdownDefinition.maxPlayers, 8);
      expect(countdownDefinition.category, GameCategory.test);
      expect(const CountdownGameModule().definition.gameId, 'countdown');
      expect(const CountdownGameModule().createEngine(), isA<CountdownEngine>());
    });
  });

  group('init', () {
    test('starts at 21 with seat0 drawing first', () {
      final t = engine.init(
        GameSetup(sessionId: 's', players: players(3)),
        testContext(1),
      );
      final s = t.state as CountdownState;
      expect(s.counter, countdownStart);
      expect(s.currentPlayerId, 'p0');
      expect(s.turnId, 't1');
      expect(t.events.map((e) => e.type), ['GAME_STARTED', 'TURN_STARTED']);
      expect(t.events.last.publicData['maxTake'], 3);
    });

    test('rejects player counts outside 2..8', () {
      expect(
        () => engine.init(
            GameSetup(sessionId: 's', players: players(1)), testContext(1)),
        throwsArgumentError,
      );
      expect(
        () => engine.init(
            GameSetup(sessionId: 's', players: players(9)), testContext(1)),
        throwsArgumentError,
      );
    });
  });

  group('validate', () {
    final s = stateWith(counter: 21, current: 0);

    test('accepts a legal take', () {
      expect(engine.validate(s, take('p0', 't1', 3)), isNull);
    });

    test('unknown command type is INVALID_COMMAND', () {
      final cmd = GameCommand(commandId: 'x', playerId: 'p0', type: 'PASS',
          turnId: 't1');
      expect(engine.validate(s, cmd)!.code, 'INVALID_COMMAND');
    });

    test('wrong player is NOT_YOUR_TURN', () {
      expect(engine.validate(s, take('p1', 't1', 1))!.code, 'NOT_YOUR_TURN');
    });

    test('null turnId is INVALID_COMMAND', () {
      expect(engine.validate(s, take('p0', null, 1))!.code, 'INVALID_COMMAND');
    });

    test('old turnId is STALE_TURN', () {
      expect(engine.validate(s, take('p0', 't0', 1))!.code, 'STALE_TURN');
    });

    test('amount 0, 4, or non-int is INVALID_COMMAND', () {
      expect(engine.validate(s, take('p0', 't1', 0))!.code, 'INVALID_COMMAND');
      expect(engine.validate(s, take('p0', 't1', 4))!.code, 'INVALID_COMMAND');
      final bad = GameCommand(commandId: 'x', playerId: 'p0', type: 'TAKE',
          turnId: 't1', data: const {'amount': '2'});
      expect(engine.validate(s, bad)!.code, 'INVALID_COMMAND');
    });

    test('amount is capped by remaining counter', () {
      final low = stateWith(counter: 2, current: 0, turn: 5);
      expect(engine.validate(low, take('p0', 't5', 2)), isNull);
      expect(engine.validate(low, take('p0', 't5', 3))!.code, 'INVALID_COMMAND');
    });

    test('finished game is INVALID_STATE', () {
      final done = stateWith(counter: 0, current: 0, turn: 9, loser: 'p1');
      expect(engine.validate(done, take('p0', 't9', 1))!.code, 'INVALID_STATE');
    });
  });

  group('apply', () {
    test('takes reduce counter and advance seat order with turn ids', () {
      final t = engine.apply(
        stateWith(counter: 21, current: 0),
        take('p0', 't1', 2),
        testContext(1),
      );
      final s = t.state as CountdownState;
      expect(s.counter, 19);
      expect(s.currentPlayerId, 'p1');
      expect(s.turnId, 't2');
      expect(t.events.map((e) => e.type), ['TAKEN', 'TURN_STARTED']);
      expect(t.events.first.publicData, {
        'turnId': 't1',
        'playerId': 'p0',
        'amount': 2,
        'counter': 19,
      });
    });

    test('seat order wraps around', () {
      final t = engine.apply(
        stateWith(counter: 10, current: 2),
        take('p2', 't4', 1),
        testContext(1),
      );
      expect((t.state as CountdownState).currentPlayerId, 'p0');
    });

    test('taking to zero ends the game with the taker as loser', () {
      final t = engine.apply(
        stateWith(counter: 3, current: 1, turn: 7),
        take('p1', 't7', 3),
        testContext(1),
      );
      final s = t.state as CountdownState;
      expect(s.finished, isTrue);
      expect(s.loserId, 'p1');
      expect(s.counter, 0);
      expect(s.turnId, isNull);
      expect(t.events.map((e) => e.type), ['TAKEN', 'GAME_FINISHED']);
      expect(t.events.last.publicData['loserId'], 'p1');
      expect(t.events.last.publicData['ranking'], ['p0', 'p2', 'p1']);
    });

    test('ranking puts non-losers in seat order then the loser', () {
      final s = stateWith(counter: 1, current: 3, n: 4, loser: 'p3');
      expect(s.ranking, ['p0', 'p1', 'p2', 'p3']);
      expect(stateWith(counter: 0, current: 0, n: 3, loser: 'p0').ranking,
          ['p1', 'p2', 'p0']);
    });
  });

  group('result', () {
    test('null until finished, then loser and turns summary', () {
      final running = stateWith(counter: 5, current: 0);
      expect(engine.result(running), isNull);
      final done = stateWith(counter: 0, current: 0, turn: 4, loser: 'p2');
      final r = engine.result(done)!;
      expect(r.losers, ['p2']);
      expect(r.ranking, ['p0', 'p1', 'p2']);
      expect(r.summary, {'turns': 4});
    });
  });

  group('views', () {
    test('publicView exposes turnId, current player and counter', () {
      final v = engine.publicView(stateWith(counter: 17, current: 1, turn: 6));
      expect(v['gameId'], 'countdown');
      expect(v['turnId'], 't6');
      expect(v['phase'], 'PLAYING');
      expect(v['currentPlayerId'], 'p1');
      expect(v['counter'], 17);
      expect(v['maxTake'], 3);
      expect(v['ranking'], isNull);
      expect(v['players'], hasLength(3));
    });

    test('publicView after finish has null turnId and ranking', () {
      final v = engine.publicView(
          stateWith(counter: 0, current: 0, turn: 2, loser: 'p0'));
      expect(v['turnId'], isNull);
      expect(v['phase'], 'FINISHED');
      expect(v['currentPlayerId'], isNull);
      expect(v['ranking'], ['p1', 'p2', 'p0']);
    });

    test('privateView allows amounts only to the current player', () {
      final s = stateWith(counter: 2, current: 0);
      expect(engine.privateView(s, 'p0')['allowedAmounts'], [1, 2]);
      expect(engine.privateView(s, 'p0')['isCurrentPlayer'], isTrue);
      expect(engine.privateView(s, 'p1')['allowedAmounts'], <int>[]);
      expect(engine.privateView(s, 'p1')['isCurrentPlayer'], isFalse);
    });

    test('publicView is JSON-encodable', () {
      expect(() => jsonEncode(engine.publicView(stateWith(counter: 21, current: 0))),
          returnsNormally);
    });
  });

  group('invariants', () {
    test('valid states pass', () {
      engine.checkInvariants(stateWith(counter: 21, current: 0));
      engine.checkInvariants(stateWith(counter: 0, current: 0, loser: 'p0'));
    });

    test('broken states throw StateError', () {
      expect(() => engine.checkInvariants(
            stateWith(counter: 0, current: 0)), throwsStateError); // running at 0
      expect(() => engine.checkInvariants(
            stateWith(counter: 4, current: 0, loser: 'p0')), throwsStateError);
      expect(() => engine.checkInvariants(
            stateWith(counter: 22, current: 0)), throwsStateError);
      expect(() => engine.checkInvariants(
            stateWith(counter: 0, current: 0, loser: 'nobody')), throwsStateError);
    });
  });
}
