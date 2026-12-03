import 'package:platform_core/platform_core.dart';
import 'package:test/test.dart';

RoomCredentials _sample() => const RoomCredentials(
      roomId: 'r1',
      playerId: 'p1',
      reconnectToken: 'secret-token',
      clientInstanceId: 'inst-1',
      hosts: ['10.0.0.5'],
      port: 8443,
      secure: true,
      certFingerprint: 'AA:BB',
    );

void main() {
  test('JSON round-trip preserves every field', () {
    final c = _sample();
    final back = RoomCredentials.fromJson(c.toJson());
    expect(back.roomId, c.roomId);
    expect(back.playerId, c.playerId);
    expect(back.reconnectToken, c.reconnectToken);
    expect(back.clientInstanceId, c.clientInstanceId);
    expect(back.hosts, c.hosts);
    expect(back.port, c.port);
    expect(back.secure, c.secure);
    expect(back.certFingerprint, c.certFingerprint);
  });

  test('copyWith rotates the token and keeps identity', () {
    final c = _sample().copyWith(reconnectToken: 'next');
    expect(c.reconnectToken, 'next');
    expect(c.playerId, 'p1');
    expect(c.roomId, 'r1');
  });

  test('toString never reveals the reconnect token', () {
    expect(_sample().toString(), isNot(contains('secret-token')));
  });

  test('fromJson rejects missing or mistyped fields with FormatException', () {
    final good = _sample().toJson();
    expect(() => RoomCredentials.fromJson({...good}..remove('roomId')),
        throwsFormatException);
    expect(() => RoomCredentials.fromJson({...good, 'port': '8443'}),
        throwsFormatException);
    expect(() => RoomCredentials.fromJson({...good, 'secure': 'yes'}),
        throwsFormatException);
    expect(() => RoomCredentials.fromJson({...good, 'hosts': [1]}),
        throwsFormatException);
    expect(() => RoomCredentials.fromJson({...good, 'reconnectToken': ''}),
        throwsFormatException);
  });
}
