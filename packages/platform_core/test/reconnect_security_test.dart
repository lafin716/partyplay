import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'support/harness.dart';

ErrorCode _errorOf(Envelope e) =>
    ErrorCode.fromWire(ErrorPayload.fromJson(e.payload).code);

Envelope _reconnectEnv(
  RoomClient c, {
  required String? sessionId,
  String? token,
}) {
  final creds = c.credentials!;
  return MessageFactory().build(
    MessageType.reconnectRequest,
    roomId: creds.roomId,
    sessionId: sessionId,
    payload: ReconnectRequestPayload(
      playerId: creds.playerId,
      reconnectToken: token ?? creds.reconnectToken,
      clientInstanceId: creds.clientInstanceId,
      lastReceivedSequence: 0,
      stateVersion: 0,
    ).toJson(),
  );
}

String _tokenFrom(RawPeer raw) => JoinAcceptedPayload.fromJson(
        raw.ofType(MessageType.reconnectAccepted).single.payload)
    .reconnectToken;

void main() {
  group('reconnect in a running game (T19)', () {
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

    void dropHostSide(RoomClient client) {
      final pid = client.current.playerId!;
      h.hostTransport.dropLink(h.host.peerIdOf(pid)!, hostNotices: true);
    }

    test('reconnect with a stale sessionId is SESSION_MISMATCH and does not '
        'attach the player', () async {
      dropHostSide(bob);
      await h.pump();
      final session = h.host.snapshot.game!.sessionId;
      final raw = RawPeer(h);
      await raw.connect();

      raw.sendEnvelope(
          _reconnectEnv(bob, sessionId: 'stale-${session.hashCode}'));
      await h.pump();
      final rejected = raw.ofType(MessageType.reconnectRejected).single;
      expect(_errorOf(rejected), ErrorCode.sessionMismatch);
      expect(h.host.peerIdOf(bob.current.playerId!), isNull);
      expect(h.host.snapshot.game!.status, GameSessionStatus.paused);
    });

    test('reconnect with the current sessionId is accepted', () async {
      dropHostSide(bob);
      await h.pump();
      final session = h.host.snapshot.game!.sessionId;
      final raw = RawPeer(h);
      await raw.connect();

      raw.sendEnvelope(_reconnectEnv(bob, sessionId: session));
      await h.pump();
      expect(raw.ofType(MessageType.reconnectAccepted), hasLength(1));
      expect(h.host.peerIdOf(bob.current.playerId!), isNotNull);
    });

    test('a wrong token is INVALID_RECONNECT_TOKEN and the player stays '
        'detached', () async {
      dropHostSide(bob);
      await h.pump();
      final raw = RawPeer(h);
      await raw.connect();

      raw.sendEnvelope(_reconnectEnv(bob,
          sessionId: null, token: 'not-the-token'));
      await h.pump();
      expect(_errorOf(raw.ofType(MessageType.reconnectRejected).single),
          ErrorCode.invalidReconnectToken);
      expect(h.host.peerIdOf(bob.current.playerId!), isNull);
    });

    test('a token rotated by a successful reconnect no longer works',
        () async {
      final oldToken = bob.credentials!.reconnectToken;
      dropHostSide(bob);
      await h.pump();
      h.advance(1000);
      bob.tick();
      await h.pump();
      expect(bob.current.status, ConnectionStatus.connected);
      expect(bob.credentials!.reconnectToken, isNot(oldToken));

      final raw = RawPeer(h);
      await raw.connect();
      raw.sendEnvelope(
          _reconnectEnv(bob, sessionId: null, token: oldToken));
      await h.pump();
      expect(_errorOf(raw.ofType(MessageType.reconnectRejected).single),
          ErrorCode.invalidReconnectToken);
    });

    test('a connection that is already bound cannot reconnect again '
        '(NOT_ALLOWED)', () async {
      dropHostSide(bob);
      await h.pump();
      final raw = RawPeer(h);
      await raw.connect();
      raw.sendEnvelope(_reconnectEnv(bob, sessionId: null));
      await h.pump();
      expect(raw.ofType(MessageType.reconnectAccepted), hasLength(1));

      raw.sendEnvelope(_reconnectEnv(bob, sessionId: null));
      await h.pump();
      final rejected = raw.ofType(MessageType.reconnectRejected);
      expect(rejected, hasLength(1));
      expect(_errorOf(rejected.single), ErrorCode.notAllowed);
    });

  });

  group('command execution on a replaced connection (T19)', () {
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

    test('a command queued on a replaced connection is not executed',
        () async {
      final oldRaw = RawPeer(h);
      await oldRaw.connect();
      oldRaw.sendEnvelope(_reconnectEnv(bob, sessionId: null));
      await h.pump();
      final oldToken = _tokenFrom(oldRaw);
      final bobId = bob.current.playerId!;

      // Control: while still bound, the old connection can change state.
      oldRaw.sendEnvelope(MessageFactory().build(MessageType.setReady,
          commandId: 'control-1', payload: {'ready': true}));
      await h.pump();
      expect(h.host.snapshot.players.firstWhere((p) => p.playerId == bobId)
          .ready, isTrue);

      // A new connection takes over; the old one fires a command in the same
      // tick, so it is queued behind the takeover.
      final newRaw = RawPeer(h);
      await newRaw.connect();
      newRaw.sendEnvelope(_reconnectEnv(bob, sessionId: null, token: oldToken));
      oldRaw.sendEnvelope(MessageFactory().build(MessageType.setReady,
          commandId: 'stale-1', payload: {'ready': false}));
      await h.pump();

      expect(newRaw.ofType(MessageType.reconnectAccepted), hasLength(1));
      expect(h.host.peerIdOf(bobId), isNotNull);
      expect(h.host.snapshot.players.firstWhere((p) => p.playerId == bobId)
          .ready, isTrue, reason: 'stale command must not execute');
    });

    test('state changes made while a player is away are visible on reconnect',
        () async {
      final bobId = bob.current.playerId!;
      final annId = ann.current.playerId!;
      h.hostTransport.dropLink(h.host.peerIdOf(bobId)!, hostNotices: true);
      await h.pump();

      await ann.setReady(true);
      await h.pump();

      h.advance(1000);
      bob.tick();
      await h.pump();
      expect(bob.current.status, ConnectionStatus.connected);
      final annView =
          bob.current.room!.players.firstWhere((p) => p.playerId == annId);
      expect(annView.ready, isTrue);
    });

    test('join after the room is closed is refused', () async {
      final res = await host.closeRoom();
      expect(res.succeeded, isTrue);
      await h.pump();

      Object? failure;
      try {
        await h.join('Late');
      } on Object catch (e) {
        failure = e;
      }
      // The host stops its transport on close, so the joiner only sees a
      // connect failure; it must not be reported as an internal error.
      expect(failure, isA<RoomJoinException>());
      expect((failure as RoomJoinException).code, ErrorCode.hostUnreachable);
    });
  });

  group('INPUT_LOCKED host-side (T19)', () {
    late Harness h;
    late RoomClient host;
    late RoomClient ann;
    late RoomClient bob;

    setUp(() async {
      h = Harness(games: [TurnGameModule(inputLock: const Duration(seconds: 2))]);
      await h.startRoom();
      host = await h.join('Host', hostSecret: h.host.hostSecret);
      ann = await h.join('Ann');
      bob = await h.join('Bob');
      await host.selectGame('turn_game');
      await host.startSeatAssignment();
      await host.claimSeat();
      await ann.claimSeat();
      await bob.claimSeat();
      await host.confirmSeats();
      for (final c in [host, ann, bob]) {
        await c.setReady(true);
      }
      await host.startGame();
      await h.pump();
    });
    tearDown(() => h.dispose());

    test('a play during the lock is INPUT_LOCKED and a retry after it works',
        () async {
      final order = h.host.snapshot.seating.order;
      final byId = {
        host.current.playerId!: host,
        ann.current.playerId!: ann,
        bob.current.playerId!: bob,
      };
      final first = byId[order[0]]!;
      final second = byId[order[1]]!;
      final hand1 = (first.current.privateView!['hand'] as List).cast<int>();
      final hand2 = (second.current.privateView!['hand'] as List).cast<int>();

      final ok = await first.sendGameCommand(
        gameId: 'turn_game',
        type: 'play',
        data: {'card': hand1.first},
        turnId: 'turn-0',
      );
      expect(ok.status, CommandStatus.accepted);

      const retryId = 'lock-retry-1';
      final locked = await second.sendGameCommand(
        gameId: 'turn_game',
        type: 'play',
        data: {'card': hand2.first},
        turnId: 'turn-1',
        commandId: retryId,
      );
      expect(locked.status, CommandStatus.rejected);
      expect(locked.errorCode, ErrorCode.inputLocked);

      h.advance(const Duration(seconds: 2).inMilliseconds + 1);
      final retry = await second.sendGameCommand(
        gameId: 'turn_game',
        type: 'play',
        data: {'card': hand2.first},
        turnId: 'turn-1',
        commandId: retryId,
      );
      expect(retry.status, CommandStatus.accepted,
          reason: 'INPUT_LOCKED must not be remembered as the outcome');
    });
  });
}
