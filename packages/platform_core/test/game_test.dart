import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  late Harness h;
  late RoomClient host;
  late RoomClient ann;
  late RoomClient bob;

  setUp(() async {
    h = Harness();
    await h.startRoom();
    host = await h.join('Host', hostSecret: h.host.hostSecret);
    ann = await h.join('Ann');
    bob = await h.join('Bob');
  });
  tearDown(() => h.dispose());

  Future<void> seatAndStart() async {
    expect((await host.selectGame('turn_game')).succeeded, isTrue);
    expect((await host.startSeatAssignment()).succeeded, isTrue);
    expect((await host.claimSeat()).succeeded, isTrue);
    expect((await ann.claimSeat()).succeeded, isTrue);
    expect((await bob.claimSeat()).succeeded, isTrue);
    expect((await host.confirmSeats()).succeeded, isTrue);
    for (final c in [host, ann, bob]) {
      expect((await c.setReady(true)).succeeded, isTrue);
    }
    final res = await host.startGame();
    expect(res.status, CommandStatus.accepted, reason: '${res.errorCode}');
    await h.pump();
  }

  test('seating: claim all seats, confirm, then order is visible', () async {
    await host.selectGame('turn_game');
    await host.startSeatAssignment();
    await ann.claimSeat();
    await host.claimSeat();
    await bob.claimSeat();
    final r = await host.confirmSeats();
    expect(r.succeeded, isTrue);
    expect(h.host.snapshot.seating.confirmed, isTrue);
    expect(h.host.snapshot.seating.order, hasLength(3));
  });

  test('reorder with a non-permutation is INVALID_SEAT_ORDER', () async {
    await host.selectGame('turn_game');
    await host.startSeatAssignment();
    await ann.claimSeat();
    await host.claimSeat();
    await bob.claimSeat();
    final r = await host.reorderSeats(['nobody', 'x', 'y']);
    expect(r.status, CommandStatus.rejected);
    expect(r.errorCode, ErrorCode.invalidSeatOrder);
  });

  test('start without confirmed seating is rejected', () async {
    await host.selectGame('turn_game');
    final r = await host.startGame();
    expect(r.status, CommandStatus.rejected);
    expect(r.errorCode, ErrorCode.invalidState);
  });

  test('full game: plays alternate, private views stay isolated', () async {
    await seatAndStart();
    final order = h.host.snapshot.seating.order;
    expect(h.host.snapshot.game, isNotNull);
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    final first = byId[order[0]]!;
    final second = byId[order[1]]!;
    final firstHand =
        (first.current.privateView!['hand'] as List).cast<int>();
    final r1 = await first.sendGameCommand(
      gameId: 'turn_game',
      type: 'play',
      data: {'card': firstHand.first},
      turnId: 'turn-0',
    );
    expect(r1.status, CommandStatus.accepted, reason: '${r1.errorCode}');
    await h.pump();

    final secondHand =
        (second.current.privateView!['hand'] as List).cast<int>();
    expect(secondHand.toSet().intersection(firstHand.toSet()), isEmpty);
    expect(first.current.privateView!['hand'], isNot(equals(secondHand)));
    // Public state never carries hands.
    expect(h.host.snapshot.game!.publicState.containsKey('hands'), isFalse);
  });

  test('wrong player on turn gets NOT_YOUR_TURN', () async {
    await seatAndStart();
    final order = h.host.snapshot.seating.order;
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    final notTurn = byId[order[1]]!;
    final hand = (notTurn.current.privateView!['hand'] as List).cast<int>();
    final r = await notTurn.sendGameCommand(
      gameId: 'turn_game',
      type: 'play',
      data: {'card': hand.first},
      turnId: 'turn-0',
    );
    expect(r.status, CommandStatus.rejected);
    expect(r.errorCode, ErrorCode.notYourTurn);
  });

  test('stale turnId is rejected with STALE_TURN', () async {
    await seatAndStart();
    final order = h.host.snapshot.seating.order;
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    final first = byId[order[0]]!;
    final hand = (first.current.privateView!['hand'] as List).cast<int>();
    final r = await first.sendGameCommand(
      gameId: 'turn_game',
      type: 'play',
      data: {'card': hand.first},
      turnId: 'turn-99',
    );
    expect(r.status, CommandStatus.rejected);
    expect(r.errorCode, ErrorCode.staleTurn);
  });

  test('duplicate commandId returns the original outcome, not a re-apply',
      () async {
    await seatAndStart();
    final order = h.host.snapshot.seating.order;
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    final first = byId[order[0]]!;
    final hand = (first.current.privateView!['hand'] as List).cast<int>();
    final a = await first.sendGameCommand(
      gameId: 'turn_game',
      type: 'play',
      data: {'card': hand.first},
      turnId: 'turn-0',
      commandId: 'dup-1',
    );
    expect(a.status, CommandStatus.accepted);
    final b = await first.sendGameCommand(
      gameId: 'turn_game',
      type: 'play',
      data: {'card': hand.first},
      turnId: 'turn-0',
      commandId: 'dup-1',
    );
    expect(b.status, CommandStatus.duplicate);
    expect(h.host.snapshot.game!.publicState['turnIndex'], 1);
  });

  test('game finishes after all moves: GAME_FINISHED and result', () async {
    await seatAndStart();
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    for (var turn = 0; turn < 6; turn++) {
      final order = h.host.snapshot.seating.order;
      final p = byId[order[turn % order.length]]!;
      final hand = (p.current.privateView!['hand'] as List).cast<int>();
      final r = await p.sendGameCommand(
        gameId: 'turn_game',
        type: 'play',
        data: {'card': hand.first},
        turnId: 'turn-$turn',
      );
      expect(r.succeeded, isTrue, reason: 'turn $turn: ${r.errorCode}');
      await h.pump();
    }
    expect(h.host.snapshot.phase, RoomPhase.result);
    expect(h.host.snapshot.lastResultGameId, 'turn_game');
  });

  test('return to lobby allows a second game', () async {
    await seatAndStart();
    final byId = {
      host.current.playerId!: host,
      ann.current.playerId!: ann,
      bob.current.playerId!: bob,
    };
    for (var turn = 0; turn < 6; turn++) {
      final order = h.host.snapshot.seating.order;
      final p = byId[order[turn % order.length]]!;
      final hand = (p.current.privateView!['hand'] as List).cast<int>();
      final r = await p.sendGameCommand(
        gameId: 'turn_game',
        type: 'play',
        data: {'card': hand.first},
        turnId: 'turn-$turn',
      );
      expect(r.succeeded, isTrue, reason: 'turn $turn: ${r.errorCode}');
      await h.pump();
    }
    // returnToLobby is only valid from the result phase.
    final ret = await host.returnToLobby();
    expect(ret.succeeded, isTrue, reason: '${ret.errorCode}');
    await h.pump();
    expect(h.host.snapshot.phase, RoomPhase.lobby);
    // Seating must be re-run for the second game.
    await host.startSeatAssignment();
    await ann.claimSeat();
    await host.claimSeat();
    await bob.claimSeat();
    expect((await host.confirmSeats()).succeeded, isTrue);
    for (final c in [host, ann, bob]) {
      await c.setReady(true);
    }
    expect((await host.startGame()).succeeded, isTrue);
  });
}
