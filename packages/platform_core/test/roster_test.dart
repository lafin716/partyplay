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

  test('undo and reset of seats are host-driven and reflected in the snapshot',
      () async {
    await host.selectGame('turn_game');
    await host.startSeatAssignment();
    expect((await ann.claimSeat()).succeeded, isTrue);
    expect((await bob.claimSeat()).succeeded, isTrue);
    expect((await host.undoSeat()).succeeded, isTrue);
    expect(h.host.snapshot.seating.order, [ann.current.playerId]);
    expect((await host.resetSeats()).succeeded, isTrue);
    expect(h.host.snapshot.seating.order, isEmpty);
    expect(h.host.snapshot.seating.active, isTrue);
  });

  test('host can kick a guest; the kicked client is removed from the roster',
      () async {
    final annId = ann.current.playerId!;
    final r = await host.kick(annId);
    expect(r.succeeded, isTrue, reason: '${r.errorCode}');
    await h.pump();
    expect(h.host.snapshot.players.map((p) => p.playerId),
        isNot(contains(annId)));
    expect(h.host.snapshot.players, hasLength(2));
    expect(ann.current.status, ConnectionStatus.closed);
    expect(ann.current.lastError, kKickedReason);
  });

  test('a guest cannot kick another player (NOT_ALLOWED)', () async {
    final r = await ann.kick(bob.current.playerId!);
    expect(r.status, CommandStatus.rejected);
    expect(r.errorCode, ErrorCode.notAllowed);
    expect(h.host.snapshot.players, hasLength(3));
  });

  test('a guest leaves and the roster shrinks', () async {
    final r = await bob.leave();
    expect(r.succeeded, isTrue, reason: '${r.errorCode}');
    await h.pump();
    expect(h.host.snapshot.players, hasLength(2));
    expect(bob.current.status, ConnectionStatus.closed);
    expect(bob.current.lastError, isNot(kKickedReason));
  });

  test('seating and roster changes are refused during an active game',
      () async {
    await host.selectGame('turn_game');
    await host.startSeatAssignment();
    await ann.claimSeat();
    await host.claimSeat();
    await bob.claimSeat();
    await host.confirmSeats();
    for (final c in [host, ann, bob]) {
      await c.setReady(true);
    }
    expect((await host.startGame()).succeeded, isTrue);
    await h.pump();
    final k = await host.kick(bob.current.playerId!);
    expect(k.status, CommandStatus.rejected);
    expect(k.errorCode, ErrorCode.invalidState);
  });
}
