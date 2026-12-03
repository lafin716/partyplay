import 'package:bot_cli/bot_cli.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';

import 'support.dart';

void main() {
  test('countdown 2p over wss with pinned fingerprint: two games', () async {
    final r = await runSim(
      SimConfig(
        players: 2,
        games: 2,
        game: 'countdown',
        tls: true,
        timings: fastTimings(),
      ),
      randomSeed: 3,
    );
    expectPassing(r);
  }, timeout: const Timeout(Duration(seconds: 90)));

  test('wss join with a wrong pinned fingerprint is rejected', () async {
    final room = await HostedRoom.open(
      maxPlayers: 2,
      config: const HostConfig(secure: true),
      timings: fastTimings(),
    );
    try {
      final host = room.invite;
      expect(host.secure, isTrue);
      expect(host.certFingerprint, isNotNull);
      final wrong = RoomInvite(
        protocolVersion: host.protocolVersion,
        roomId: host.roomId,
        hosts: const ['127.0.0.1'],
        port: host.port,
        joinToken: host.joinToken,
        maxPlayers: host.maxPlayers,
        secure: true,
        certFingerprint: '0' * 64,
      );
      await expectLater(room.joinGuest(wrong, 'mallory'), throwsA(anything));
      expect(room.guests, isEmpty);
    } finally {
      await room.dispose();
    }
  }, timeout: const Timeout(Duration(seconds: 30)));
}
