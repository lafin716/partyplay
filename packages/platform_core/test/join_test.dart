import 'dart:convert';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'support/harness.dart';

void main() {
  group('join', () {
    late Harness h;
    setUp(() async {
      h = Harness();
      await h.startRoom();
    });
    tearDown(() => h.dispose());

    test('host joins with host secret and is marked as host', () async {
      final host = await h.join('Host',
          instance: 'host-1', hostSecret: h.host.hostSecret);
      expect(host.current.status, ConnectionStatus.connected);
      expect(host.current.isHost, isTrue);
      expect(host.current.room!.players.single.isHost, isTrue);
    });

    test('a guest joins and the roster shows both players', () async {
      final host = await h.join('Host', hostSecret: h.host.hostSecret);
      final guest = await h.join('Ann');
      expect(guest.current.isHost, isFalse);
      expect(guest.current.room!.players.map((p) => p.nickname),
          containsAll(['Host', 'Ann']));
      expect(host.current.room!.players, hasLength(2));
    });

    test('8 players fit and the 9th gets ROOM_FULL', () async {
      await h.join('P0', hostSecret: h.host.hostSecret);
      for (var i = 1; i < 8; i++) {
        await h.join('P$i');
      }
      expect(h.host.snapshot.players, hasLength(8));
      final ninth = h.newClient();
      await expectLater(
        ninth.join(
          invite: h.invite,
          profile: const PlayerProfile(nickname: 'P8', avatarId: 'a'),
          clientInstanceId: 'inst-P8',
        ),
        throwsA(isA<RoomJoinException>()
            .having((e) => e.code, 'code', ErrorCode.roomFull)),
      );
    });

    test('wrong join token is rejected with INVALID_JOIN_TOKEN', () async {
      final bad = RoomInvite(
        protocolVersion: h.invite.protocolVersion,
        roomId: h.invite.roomId,
        hosts: h.invite.hosts,
        port: h.invite.port,
        joinToken: 'nope',
        maxPlayers: 8,
        secure: h.invite.secure,
      );
      await expectLater(
        h.join('X', inviteOverride: bad),
        throwsA(isA<RoomJoinException>()
            .having((e) => e.code, 'code', ErrorCode.invalidJoinToken)),
      );
    });

    test('expired join token is rejected with JOIN_TOKEN_EXPIRED', () async {
      h.advance(const RoomTimings().joinTokenTtl.inMilliseconds + 1);
      await expectLater(
        h.join('Late'),
        throwsA(isA<RoomJoinException>()
            .having((e) => e.code, 'code', ErrorCode.joinTokenExpired)),
      );
    });

    test('rotated join token invalidates the old QR', () async {
      final old = h.invite;
      h.host.rotateJoinToken();
      await expectLater(
        h.join('Old', inviteOverride: old),
        throwsA(isA<RoomJoinException>()
            .having((e) => e.code, 'code', ErrorCode.invalidJoinToken)),
      );
    });

    test('same device joining again is rejected; no duplicate seat',
        () async {
      final first = await h.join('Ann', instance: 'device-A');
      final firstId = first.current.playerId;
      await expectLater(
        h.join('Ann', instance: 'device-A'),
        throwsA(isA<RoomJoinException>()
            .having((e) => e.code, 'code', ErrorCode.notAllowed)),
      );
      await h.pump();
      expect(h.host.snapshot.players, hasLength(1));
      expect(first.current.status, ConnectionStatus.connected,
          reason: 'a JOIN with a known clientInstanceId must not hijack '
              'the existing connection (reconnect token required)');
      expect(first.current.playerId, firstId);
    });
  });

  group('protocol validation', () {
    late Harness h;
    late RawPeer raw;
    setUp(() async {
      h = Harness();
      await h.startRoom();
      raw = RawPeer(h);
      await raw.connect();
    });
    tearDown(() => h.dispose());

    ErrorCode errorOf(Envelope e) =>
        ErrorCode.fromWire(ErrorPayload.fromJson(e.payload).code);

    test('protocol version mismatch returns PROTOCOL_VERSION_MISMATCH',
        () async {
      final env = MessageFactory().build(MessageType.ping).toJson();
      env['protocolVersion'] = 99;
      raw.sendText(jsonEncode(env));
      await h.pump();
      expect(errorOf(raw.ofType(MessageType.error).single),
          ErrorCode.protocolVersionMismatch);
    });

    test('malformed JSON returns MALFORMED_MESSAGE', () async {
      raw.sendText('{not json');
      await h.pump();
      expect(errorOf(raw.ofType(MessageType.error).single),
          ErrorCode.malformedMessage);
    });

    test('oversized frame closes the link (transport cap), no ERROR reply',
        () async {
      raw.sendText('{"pad":"${'x' * (kMaxMessageBytes + 10)}"}');
      await h.pump();
      expect(raw.inbox, isEmpty);
      expect(h.host.isRunning, isTrue);
    });

    test('codec rejects oversized text with MESSAGE_TOO_LARGE', () {
      final r = const EnvelopeCodec()
          .decode('{"pad":"${'x' * (kMaxMessageBytes + 10)}"}');
      expect(r, isA<DecodeFailure>());
      expect((r as DecodeFailure).code, ErrorCode.messageTooLarge);
    });

    test('unknown message type returns UNKNOWN_MESSAGE_TYPE', () async {
      final env = MessageFactory().build(MessageType.ping).toJson();
      env['messageType'] = 'NOT_A_REAL_TYPE';
      raw.sendText(jsonEncode(env));
      await h.pump();
      expect(errorOf(raw.ofType(MessageType.error).single),
          ErrorCode.unknownMessageType);
    });

    test('ping is answered with pong before joining', () async {
      raw.sendEnvelope(MessageFactory().build(MessageType.ping));
      await h.pump();
      expect(raw.ofType(MessageType.pong), hasLength(1));
    });

    test('commands before joining return NOT_AUTHENTICATED', () async {
      raw.sendEnvelope(MessageFactory().build(MessageType.setReady,
          commandId: 'c-1', payload: {'ready': true}));
      await h.pump();
      expect(errorOf(raw.ofType(MessageType.error).single),
          ErrorCode.notAuthenticated);
    });

    test('client-supplied playerId is ignored (identity is the connection)',
        () async {
      final host = await h.join('Host', hostSecret: h.host.hostSecret);
      await h.join('Ann');
      final victim = host.current.playerId!;
      // An unauthenticated peer forges the host's playerId in the envelope.
      raw.sendEnvelope(MessageFactory().build(MessageType.setReady,
          commandId: 'forge-1',
          playerId: victim,
          payload: {'ready': true}));
      await h.pump();
      expect(errorOf(raw.ofType(MessageType.error).single),
          ErrorCode.notAuthenticated);
      expect(
        h.host.snapshot.players.firstWhere((p) => p.playerId == victim).ready,
        isFalse,
      );
    });

    test('non-host cannot select a game (NOT_ALLOWED)', () async {
      await h.join('Host', hostSecret: h.host.hostSecret);
      final guest = await h.join('Ann');
      final res = await guest.selectGame('turn_game');
      expect(res.status, CommandStatus.rejected);
      expect(res.errorCode, ErrorCode.notAllowed);
    });
  });
}
