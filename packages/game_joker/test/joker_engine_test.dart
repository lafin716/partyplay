import 'dart:convert';

import 'package:game_core/game_core.dart';
import 'package:game_joker/game_joker.dart';
import 'package:test/test.dart';

import 'support/joker_fixtures.dart';

GameSetup setupFor(int n, {Map<String, Object> settings = const {}}) => GameSetup(
      sessionId: 's',
      players: players(n),
      settings: settings,
    );

/// A finished 2-player game: p0 draws the joker from p1 and loses.
JokerState finishedGame() {
  final s = midTurnState(seats: [
    seat('p0', 0, [card('secret-a', 2)]),
    seat('p1', 1, [joker('secret-j')]),
  ], drawer: 0, target: 1);
  return JokerEngine()
      .apply(s, draw('p0', 't1', 'h-secret-1'), testContext())
      .state as JokerState;
}

void main() {
  late JokerEngine engine;
  setUp(() => engine = JokerEngine());

  group('init', () {
    test('deals all 53 cards with one joker and passes invariants for 2..8 players', () {
      for (var n = 2; n <= 8; n++) {
        final t = engine.init(setupFor(n), testContext(n));
        final s = t.state as JokerState;
        final inHands = s.seats.fold<int>(0, (a, x) => a + x.hand.length);
        expect(inHands + s.removedPairs.length * 2, jokerDeckSize, reason: 'n=$n');
        expect(() => checkJokerInvariants(s), returnsNormally, reason: 'n=$n');
      }
    });

    test('seat0 start: first seat draws; GAME_STARTED and TURN_STARTED emitted', () {
      final t = engine.init(setupFor(4), testContext(2));
      final s = t.state as JokerState;
      expect(s.currentPlayerId, 'p0');
      expect(s.turnNumber, 1);
      expect(t.events.first.type, 'GAME_STARTED');
      expect(t.events.first.publicData, {'playerCount': 4, 'startingPlayerId': 'p0'});
      expect(typesOf(t.events), contains('TURN_STARTED'));
      expect(engine.currentTurnId(s), 't1');
    });

    test('random start is deterministic for the same seed', () {
      final settings = {'startingPlayer': 'random'};
      final a = engine.init(setupFor(5, settings: settings), testContext(11)).state as JokerState;
      final b = JokerEngine().init(setupFor(5, settings: settings), testContext(11)).state as JokerState;
      expect(a.currentPlayerId, b.currentPlayerId);
      expect(a.handleOrder, b.handleOrder);
    });

    test('handles are unique and map one-to-one onto the target hand', () {
      final s = engine.init(setupFor(3), testContext(4)).state as JokerState;
      expect(s.handles.length, s.handleOrder.length);
      expect(s.handles.length, s.seats[s.targetIndex].hand.length);
    });
  });

  group('validate', () {
    late JokerState running;
    setUp(() {
      running = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5), joker('secret-j')]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
    });

    test('DRAW_CARD rejections follow the documented order', () {
      expect(engine.validate(running, draw('p1', 't1', 'h-secret-1'))!.code, 'NOT_YOUR_TURN');
      expect(engine.validate(running, draw('p0', null, 'h-secret-1'))!.code, 'INVALID_COMMAND');
      expect(engine.validate(running, draw('p0', 't9', 'h-secret-1'))!.code, 'STALE_TURN');
      expect(engine.validate(running, draw('p0', 't1', 'nope'))!.code, 'INVALID_COMMAND');
      expect(engine.validate(running, draw('p0', 't1', 'h-secret-1')), isNull);
    });

    test('DRAW_CARD on a finished game is INVALID_STATE', () {
      expect(engine.validate(finishedGame(), draw('p0', 't1', 'x'))!.code, 'INVALID_STATE');
    });

    test('SHUFFLE_HAND rejects unseated and finished players', () {
      final withFinished = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5)]),
        seat('p2', 2, const [], finishRank: 1),
      ], drawer: 0, target: 1, finishOrder: const ['p2']);
      expect(engine.validate(withFinished, command('zz', 'SHUFFLE_HAND'))!.code, 'INVALID_COMMAND');
      expect(engine.validate(withFinished, command('p2', 'SHUFFLE_HAND'))!.code, 'INVALID_STATE');
      expect(engine.validate(withFinished, command('p0', 'SHUFFLE_HAND')), isNull);
    });

    test('ACKNOWLEDGE_RESULT is INVALID_STATE before the game finishes', () {
      expect(engine.validate(running, command('p0', 'ACKNOWLEDGE_RESULT'))!.code, 'INVALID_STATE');
    });

    test('unknown command type is INVALID_COMMAND', () {
      expect(engine.validate(running, command('p0', 'DANCE'))!.code, 'INVALID_COMMAND');
    });
  });

  group('apply DRAW_CARD', () {
    test('plain transfer: card moves, no pair, turn passes to the target', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5), joker('secret-j')]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
      final t = engine.apply(s, draw('p0', 't1', 'h-secret-1'), testContext());
      final next = t.state as JokerState;

      expect(typesOf(t.events), ['CARD_TRANSFERRED', 'TURN_FINISHED', 'TURN_STARTED']);
      expect(next.seats[0].hand.map((c) => c.cardId), ['secret-a', 'secret-b']);
      expect(next.seats[1].hand.map((c) => c.cardId), ['secret-j']);
      expect(next.currentPlayerId, 'p1');
      expect(next.targetPlayerId, 'p2');
      expect(next.turnNumber, 2);
      expect(t.inputLock, jokerInputLock);
      expect(jokerInputLock, const Duration(milliseconds: 900));
    });

    test('CARD_TRANSFERRED: public has no face; private only to each side', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5)]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
      final ev = engine.apply(s, draw('p0', 't1', 'h-secret-1'), testContext()).events.first;

      expect(ev.publicData, {'turnId': 't1', 'drawerId': 'p0', 'targetId': 'p1'});
      expect(ev.dataFor('p0')['private'], {
        'card': {'cardId': 'secret-b', 'rank': 5, 'suit': 'spades', 'joker': false},
        'handleIndex': 0,
      });
      expect(ev.dataFor('p1')['private'], {'removedCardId': 'secret-b'});
      expect(ev.dataFor('p2')['private'], isNull);
    });

    test('drawer pair removal emits PAIR_REMOVED with public rank and suits', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 5)]),
        seat('p1', 1, [card('secret-b', 5, JokerSuit.hearts), joker('secret-j')]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
      final t = engine.apply(s, draw('p0', 't1', 'h-secret-1'), testContext());
      final pair = t.events.firstWhere((e) => e.type == 'PAIR_REMOVED');
      expect(pair.publicData, {'playerId': 'p0', 'rank': 5, 'suits': ['spades', 'hearts']});
      final next = t.state as JokerState;
      expect(next.seats[0].hand, isEmpty);
      expect(next.seats[0].finished, isTrue);
      expect(next.finishOrder, ['p0']);
      expect(typesOf(t.events), contains('PLAYER_FINISHED'));
      expect(next.currentPlayerId, 'p1');
    });

    test('target emptied: finishes first; turn skips finished seats', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5)]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
      final t = engine.apply(s, draw('p0', 't1', 'h-secret-1'), testContext());
      final next = t.state as JokerState;
      expect(next.finishOrder, ['p1']);
      expect(next.seats[1].finishRank, 1);
      expect(next.currentPlayerId, 'p2');
      expect(next.targetPlayerId, 'p0');
    });

    test('second-to-last finisher ends the game; loser holds the joker', () {
      final next = finishedGame();
      expect(next.finished, isTrue);
      expect(next.loserId, 'p0');
      expect(next.turnId, isNull);
      expect(next.handles, isEmpty);
      expect(next.drawerIndex, -1);
      expect(next.seats[0].hand.map((c) => c.cardId), ['secret-a', 'secret-j']);
      expect(next.seats[0].hand.any((c) => c.isJoker), isTrue);
      final t = JokerEngine().apply(
        midTurnState(seats: [
          seat('p0', 0, [card('secret-a', 2)]),
          seat('p1', 1, [joker('secret-j')]),
        ], drawer: 0, target: 1),
        draw('p0', 't1', 'h-secret-1'),
        testContext(),
      );
      final fin = t.events.firstWhere((e) => e.type == 'GAME_FINISHED');
      expect(fin.publicData, {'ranking': ['p1', 'p0'], 'loserId': 'p0'});
      expect(typesOf(t.events), isNot(contains('TURN_STARTED')));
    });

    test('result() reports ranking, loser and summary once finished', () {
      final r = engine.result(finishedGame())!;
      expect(r.ranking, ['p1', 'p0']);
      expect(r.losers, ['p0']);
      expect(r.summary, {'turns': 1, 'removedPairs': 0});
      expect(engine.result(midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5)]),
      ], drawer: 0, target: 1)), isNull);
    });
  });

  group('SHUFFLE_HAND', () {
    test('reorders the hand and emits HAND_SHUFFLED with the count only', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5), card('secret-c', 6), card('secret-d', 8), joker('secret-j')]),
        seat('p2', 2, [card('secret-e', 7)]),
      ], drawer: 0, target: 1);
      final t = engine.apply(s, command('p1', 'SHUFFLE_HAND'), testContext(3));
      expect(t.events.single.type, 'HAND_SHUFFLED');
      expect(t.events.single.publicData, {'playerId': 'p1', 'cardCount': 4});
      final next = t.state as JokerState;
      expect(next.seats[1].hand.map((c) => c.cardId).toSet(),
          {'secret-b', 'secret-c', 'secret-d', 'secret-j'});
    });

    test('shuffling the target regenerates handles over the same cards', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2)]),
        seat('p1', 1, [card('secret-b', 5), card('secret-c', 6), joker('secret-j')]),
        seat('p2', 2, [card('secret-e', 7)]),
      ], drawer: 0, target: 1);
      final next = engine.apply(s, command('p1', 'SHUFFLE_HAND'), testContext(8)).state as JokerState;
      expect(next.handleOrder.length, 3);
      expect(next.handles.values.toSet(), {'secret-b', 'secret-c', 'secret-j'});
      expect(next.handles.keys.toSet().intersection(s.handles.keys.toSet()), isEmpty);
    });

    test('shuffling a non-target keeps handles unchanged', () {
      final s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2), card('secret-x', 4)]),
        seat('p1', 1, [card('secret-b', 5)]),
        seat('p2', 2, [card('secret-e', 7)]),
      ], drawer: 0, target: 1);
      final next = engine.apply(s, command('p0', 'SHUFFLE_HAND'), testContext(8)).state as JokerState;
      expect(next.handles, s.handles);
    });
  });

  group('ACKNOWLEDGE_RESULT', () {
    test('records acks sorted with no events; a repeat ack is INVALID_STATE', () {
      final done = finishedGame();
      final t1 = engine.apply(done, command('p1', 'ACKNOWLEDGE_RESULT'), testContext());
      expect(t1.events, isEmpty);
      final s1 = t1.state as JokerState;
      expect(s1.acks, ['p1']);
      final s2 = engine.apply(s1, command('p0', 'ACKNOWLEDGE_RESULT'), testContext()).state;
      expect((s2 as JokerState).acks, ['p0', 'p1']);
      expect(engine.validate(s2, command('p1', 'ACKNOWLEDGE_RESULT'))!.code, 'INVALID_STATE');
    });
  });

  group('views', () {
    late JokerState s;
    setUp(() {
      s = midTurnState(seats: [
        seat('p0', 0, [card('secret-a', 2), card('secret-x', 4)]),
        seat('p1', 1, [card('secret-b', 5), joker('secret-j')]),
        seat('p2', 2, [card('secret-c', 7)]),
      ], drawer: 0, target: 1);
    });

    test('publicView has the documented keys and leaks no card ids or handles', () {
      final v = engine.publicView(s);
      expect(v.keys.toSet(), {
        'gameId', 'turnId', 'phase', 'currentPlayerId', 'targetPlayerId', 'players',
        'removedPairs', 'finishOrder', 'loserId', 'ranking', 'acks', 'rules',
      });
      expect(v['gameId'], 'joker');
      expect(v['phase'], 'PLAYING');
      expect(v['turnId'], 't1');
      expect(v['currentPlayerId'], 'p0');
      expect(v['targetPlayerId'], 'p1');
      expect(v['players'], [
        {'playerId': 'p0', 'seatIndex': 0, 'nickname': 'p0', 'cardCount': 2, 'finished': false, 'finishRank': null},
        {'playerId': 'p1', 'seatIndex': 1, 'nickname': 'p1', 'cardCount': 2, 'finished': false, 'finishRank': null},
        {'playerId': 'p2', 'seatIndex': 2, 'nickname': 'p2', 'cardCount': 1, 'finished': false, 'finishRank': null},
      ]);
      final text = jsonEncode(v);
      expect(text.contains('secret-'), isFalse);
      expect(text.contains('h-secret'), isFalse);
    });

    test('privateView: drawer sees handles; others see none; hand is owner-only', () {
      final drawerView = engine.privateView(s, 'p0');
      expect(drawerView['isCurrentDrawer'], isTrue);
      expect(drawerView['targetHandles'], s.handleOrder);
      expect(drawerView['hand'], [
        {'rank': 2, 'suit': 'spades', 'joker': false},
        {'rank': 4, 'suit': 'spades', 'joker': false},
      ]);
      final other = engine.privateView(s, 'p2');
      expect(other['isCurrentDrawer'], isFalse);
      expect(other['targetHandles'], isEmpty);
      expect(other['hand'], [{'rank': 7, 'suit': 'spades', 'joker': false}]);
      expect(engine.privateView(s, 'nobody')['hand'], isEmpty);
    });

    test('finished view: phase FINISHED, turnId null, ranking and loser present', () {
      final done = finishedGame();
      final v = engine.publicView(done);
      expect(v['phase'], 'FINISHED');
      expect(v['turnId'], isNull);
      expect(v['ranking'], ['p1', 'p0']);
      expect(v['loserId'], 'p0');
      expect(engine.privateView(done, 'p0')['isCurrentDrawer'], isFalse);
    });
  });
}
