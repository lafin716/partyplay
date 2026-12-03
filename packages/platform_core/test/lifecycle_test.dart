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
    await host.selectGame('turn_game');
    await host.startSeatAssignment();
    await ann.claimSeat();
    await host.claimSeat();
    await bob.claimSeat();
    await host.confirmSeats();
    for (final c in [host, ann, bob]) {
      await c.setReady(true);
    }
    await host.startGame();
    await h.pump();
  });
  tearDown(() => h.dispose());

  /// Drop the transport link for [client] from the host side.
  void dropHostSide(RoomClient client) {
    final pid = client.current.playerId!;
    final peer = h.host.peerIdOf(pid)!;
    h.hostTransport.dropLink(peer, hostNotices: true);
  }

  test('link loss pauses the game and broadcasts GAME_PAUSED', () async {
    final events = <MessageType>[];
    final sub = ann.roomEvents.listen((e) => events.add(e.type));
    dropHostSide(bob);
    await h.pump();
    expect(h.host.snapshot.pause, isNotNull);
    expect(h.host.snapshot.game!.status, GameSessionStatus.paused);
    await h.pump();
    expect(events, contains(MessageType.gamePaused));
    await sub.cancel();
  });

  test('reconnect within grace resumes the game (GAME_RESUMED)', () async {
    dropHostSide(bob);
    await h.pump();
    expect(h.host.snapshot.game!.status, GameSessionStatus.paused);

    h.advance(1000);
    bob.tick();
    await h.pump();
    expect(bob.current.status, ConnectionStatus.connected);
    expect(h.host.snapshot.pause, isNull);
    expect(h.host.snapshot.game!.status, GameSessionStatus.running);
  });

  test('reconnect replaces the old connection and rotates the token',
      () async {
    final oldToken = bob.credentials!.reconnectToken;
    dropHostSide(bob);
    await h.pump();
    h.advance(1000);
    bob.tick();
    await h.pump();
    expect(bob.credentials!.reconnectToken, isNot(oldToken));
    expect(bob.current.status, ConnectionStatus.connected);
  });

  test('grace expiry aborts the game with player_timeout', () async {
    dropHostSide(bob);
    await h.pump();
    h.advance(const RoomTimings().reconnectGrace.inMilliseconds + 1);
    h.host.tick();
    await h.pump();
    expect(h.host.snapshot.game, isNull);
    expect(h.host.snapshot.phase, RoomPhase.lobby);
  });

  test('heartbeat timeout on a client triggers reconnecting state', () async {
    h.advance(const RoomTimings().heartbeatTimeout.inMilliseconds + 1);
    ann.tick();
    expect(ann.current.status, ConnectionStatus.reconnecting);
  });

  test('closeRoom notifies guests with ROOM_CLOSED and they go closed',
      () async {
    final r = await host.closeRoom();
    expect(r.succeeded, isTrue);
    await h.pump();
    expect(ann.current.status, ConnectionStatus.closed);
    expect(bob.current.status, ConnectionStatus.closed);
  });

  test('closeRoom revokes join token, host secret and invite', () async {
    expect(h.host.hostSecret, isNotNull);
    await host.closeRoom();
    await h.pump();
    expect(h.host.hostSecret, isNull);
    expect(() => h.host.invite, throwsStateError);
    expect(() => h.host.rotateJoinToken(), throwsStateError);
  });
}
