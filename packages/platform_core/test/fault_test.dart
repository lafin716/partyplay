import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';

import 'support/harness.dart';

ErrorCode _errorOf(Envelope e) =>
    ErrorCode.fromWire(ErrorPayload.fromJson(e.payload).code);

void main() {
  group('flooding and connection limits (T13)', () {
    test('messages beyond maxMessagesPerSecond get RATE_LIMITED', () async {
      final h = Harness();
      await h.startRoom(config: const HostConfig(maxMessagesPerSecond: 5));
      final raw = RawPeer(h);
      await raw.connect();

      for (var i = 0; i < 8; i++) {
        raw.sendEnvelope(MessageFactory().build(MessageType.ping));
      }
      await h.pump();

      expect(raw.ofType(MessageType.pong), hasLength(5));
      final limited = raw
          .ofType(MessageType.error)
          .where((e) => _errorOf(e) == ErrorCode.rateLimited);
      expect(limited, hasLength(3));
      await h.dispose();
    });

    test('the window resets after a second, so traffic resumes', () async {
      final h = Harness();
      await h.startRoom(config: const HostConfig(maxMessagesPerSecond: 2));
      final raw = RawPeer(h);
      await raw.connect();
      for (var i = 0; i < 3; i++) {
        raw.sendEnvelope(MessageFactory().build(MessageType.ping));
      }
      await h.pump();
      expect(raw.ofType(MessageType.pong), hasLength(2));

      h.advance(1000);
      raw.sendEnvelope(MessageFactory().build(MessageType.ping));
      await h.pump();
      expect(raw.ofType(MessageType.pong), hasLength(3));
      await h.dispose();
    });

    test('connections beyond maxConnections are refused at the transport',
        () async {
      final h = Harness();
      await h.startRoom(config: const HostConfig(maxConnections: 2));
      final a = RawPeer(h);
      await a.connect();
      final b = RawPeer(h);
      await b.connect();

      final c = RawPeer(h);
      await expectLater(c.connect(), throwsA(isA<TransportException>()));
      await h.dispose();
    });
  });

  group('concurrency (T13)', () {
    late Harness h;
    setUp(() async {
      h = Harness();
      await h.startRoom();
    });
    tearDown(() => h.dispose());

    test('8 players joining at once all appear once in the roster',
        () async {
      await h.join('Host', hostSecret: h.host.hostSecret);
      final joined = await Future.wait([
        for (var i = 0; i < 7; i++) h.join('Guest$i'),
      ]);
      await h.pump();

      expect(joined.every((c) => c.current.status == ConnectionStatus.connected),
          isTrue);
      final players = h.host.snapshot.players;
      expect(players, hasLength(8));
      expect(players.map((p) => p.playerId).toSet(), hasLength(8));
      expect(players.map((p) => p.nickname).toSet(), hasLength(8));
    });

    test('9 players (host plus 8 guests) joining at once: exactly one gets ROOM_FULL',
        () async {
      await h.join('Host', hostSecret: h.host.hostSecret);
      final results = await Future.wait([
        for (var i = 0; i < 8; i++)
          () async {
            try {
              await h.join('Guest$i');
              return null;
            } on RoomJoinException catch (e) {
              return e.code;
            }
          }(),
      ]);
      await h.pump();

      expect(results.whereType<ErrorCode>().toList(), [ErrorCode.roomFull]);
      expect(h.host.snapshot.players, hasLength(8));
    });
  });

  group('host silence (T13)', () {
    test('when the host stops sending, clients detect heartbeat timeout and '
        'go reconnecting rather than failed', () async {
      final h = Harness();
      await h.startRoom();
      await h.join('Host', hostSecret: h.host.hostSecret);
      final ann = await h.join('Ann');
      expect(ann.current.status, ConnectionStatus.connected);

      // The host process is gone: it neither ticks nor sends anything.
      h.advance(const RoomTimings().heartbeatTimeout.inMilliseconds + 1);
      ann.tick();
      expect(ann.current.status, ConnectionStatus.reconnecting);
      expect(ann.current.status, isNot(ConnectionStatus.failed));
      await h.dispose();
    });
  });
}
