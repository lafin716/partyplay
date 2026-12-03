import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

void main() {
  const codec = EnvelopeCodec();
  final f = MessageFactory(ids: SequentialIdGenerator(), clock: () => 1000);

  group('Envelope codec', () {
    test('roundtrip keeps every field', () {
      final e = Envelope(
        messageId: 'm1',
        messageType: MessageType.gameCommand,
        roomId: 'r',
        sessionId: 's',
        playerId: 'p',
        commandId: 'c',
        sequence: 3,
        stateVersion: 9,
        turnId: 't1',
        timestamp: 42,
        payload: {'a': 1},
      );
      final r = codec.decode(e.encode());
      expect(r, isA<DecodeOk>());
      final d = (r as DecodeOk).envelope;
      expect(d.toJson(), e.toJson());
      expect(d.kind, MessageKind.command);
    });

    test('rejects invalid json', () {
      final r = codec.decode('{nope');
      expect((r as DecodeFailure).code, ErrorCode.malformedMessage);
    });

    test('rejects non object and missing id', () {
      expect((codec.decode('[1]') as DecodeFailure).code,
          ErrorCode.malformedMessage);
      expect(
          (codec.decode(jsonEncode({
            'protocolVersion': 1,
            'messageType': 'PING',
          })) as DecodeFailure)
              .code,
          ErrorCode.malformedMessage);
    });

    test('rejects unknown type with messageId', () {
      final r = codec.decode(jsonEncode({
        'protocolVersion': 1,
        'messageId': 'x',
        'messageType': 'HACK',
      })) as DecodeFailure;
      expect(r.code, ErrorCode.unknownMessageType);
      expect(r.messageId, 'x');
    });

    test('rejects version mismatch', () {
      final r = codec.decode(jsonEncode({
        'protocolVersion': 99,
        'messageId': 'x',
        'messageType': 'PING',
      })) as DecodeFailure;
      expect(r.code, ErrorCode.protocolVersionMismatch);
    });

    test('rejects oversized', () {
      final big = 'a' * (kMaxMessageBytes + 1);
      expect((codec.decode(big) as DecodeFailure).code,
          ErrorCode.messageTooLarge);
      // multibyte characters counted in utf8 bytes
      final env = f.build(MessageType.ping,
          payload: {'x': '가' * (kMaxMessageBytes ~/ 3 + 10)});
      expect((codec.decode(env.encode()) as DecodeFailure).code,
          ErrorCode.messageTooLarge);
    });

    test('rejects wrong field types', () {
      final r = codec.decode(jsonEncode({
        'protocolVersion': 1,
        'messageId': 'x',
        'messageType': 'PING',
        'sequence': 'one',
      })) as DecodeFailure;
      expect(r.code, ErrorCode.malformedMessage);
      final r2 = codec.decode(jsonEncode({
        'protocolVersion': 1,
        'messageId': 'x',
        'messageType': 'PING',
        'payload': [1],
      })) as DecodeFailure;
      expect(r2.code, ErrorCode.malformedMessage);
    });
  });

  group('Payloads', () {
    test('room snapshot json roundtrip (nested)', () {
      const snap = RoomSnapshot(
        roomId: 'r',
        hostPlayerId: 'p1',
        maxPlayers: 8,
        phase: RoomPhase.inGame,
        players: [
          PlayerSummary(
              playerId: 'p1', nickname: '민지', avatarId: 'cat', isHost: true),
        ],
        seating: SeatingState(order: ['p1'], confirmed: true),
        game: GameSessionSummary(
            sessionId: 's',
            gameId: 'joker',
            gameVersion: 1,
            status: GameSessionStatus.paused),
        pause: PauseInfo(reason: 'player_disconnected'),
      );
      final json = jsonDecode(jsonEncode(snap.toJson()));
      expect(RoomSnapshot.fromJson(json as Map<String, dynamic>), snap);
    });
  });

  group('Invite', () {
    test('roundtrip', () {
      const inv = RoomInvite(
        protocolVersion: 1,
        roomId: 'room1',
        hosts: ['192.168.0.10', '172.20.10.1'],
        port: 40123,
        joinToken: 'tok',
        maxPlayers: 8,
        secure: true,
        certFingerprint:
            'ab0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcd',
      );
      final p = RoomInvite.parse(inv.toString());
      expect(p.hosts, inv.hosts);
      expect(p.port, 40123);
      expect(p.secure, true);
      expect(p.certFingerprint, inv.certFingerprint);
      expect(p.isCompatible, true);
    });

    test('rejects garbage and bad hosts', () {
      expect(() => RoomInvite.parse('https://example.com'),
          throwsA(isA<InviteParseException>()));
      expect(
          () => RoomInvite.parse(
              'partyplay://join?v=1&r=a&h=evil.com&p=1&t=x'),
          throwsA(isA<InviteParseException>()));
      expect(
          () => RoomInvite.parse(
              'partyplay://join?v=1&r=a&h=10.0.0.1&p=1&t=x&s=wss'),
          throwsA(isA<InviteParseException>()));
    });

    test('nearby name: roundtrip with LAN fallback', () {
      const inv = RoomInvite(
        protocolVersion: 1,
        roomId: 'room1',
        hosts: ['192.168.0.10'],
        port: 40123,
        joinToken: 'tok',
        maxPlayers: 8,
        secure: false,
        nearbyName: 'PPabc123XYZ',
      );
      final p = RoomInvite.parse(inv.toString());
      expect(p.nearbyName, 'PPabc123XYZ');
      expect(p.hasLan, true);
      expect(p.hosts, ['192.168.0.10']);
    });

    test('nearby-only invite omits h/p', () {
      const inv = RoomInvite(
        protocolVersion: 1,
        roomId: 'room1',
        hosts: [],
        port: 0,
        joinToken: 'tok',
        maxPlayers: 8,
        secure: false,
        nearbyName: 'PPabc123',
      );
      final s = inv.toString();
      expect(s.contains('h='), false);
      final p = RoomInvite.parse(s);
      expect(p.hasLan, false);
      expect(p.nearbyName, 'PPabc123');
    });

    test('nearby name is validated; legacy invite has none', () {
      expect(
          () => RoomInvite.parse(
              'partyplay://join?v=1&r=a&t=x&n=bad%20name!'),
          throwsA(isA<InviteParseException>()));
      expect(() => RoomInvite.parse('partyplay://join?v=1&r=a&t=x'),
          throwsA(isA<InviteParseException>()));
      final legacy = RoomInvite.parse(
          'partyplay://join?v=1&r=a&h=10.0.0.1&p=4000&t=x');
      expect(legacy.nearbyName, isNull);
      expect(legacy.hasLan, true);
    });
  });

  test('LogMask hides secrets', () {
    final m = LogMask.mask({
      'joinToken': 'secret',
      'payload': {
        'hand': [1, 2],
        'nickname': 'a'
      },
    }) as Map;
    expect(m['joinToken'], '***');
    expect((m['payload'] as Map)['hand'], '***');
    expect((m['payload'] as Map)['nickname'], 'a');
  });
}
