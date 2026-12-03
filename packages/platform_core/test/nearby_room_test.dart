import 'package:game_core/game_core.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_nearby/testing.dart';
import 'package:transport_nearby/transport_nearby.dart';

import 'support/harness.dart';

Future<void> pump([int n = 40]) async {
  for (var i = 0; i < n; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

const _profile = PlayerProfile(nickname: 'ann', avatarId: 'avatar-1');

void main() {
  test('nearby-only room: invite has no LAN, join + resume over Nearby',
      () async {
    final net = FakeNearbyNetwork();
    final hp = net.createPlatform();
    final host = RoomHost(
        transport: NearbyHostTransport(hp),
        registry: GameRegistry([TurnGameModule()]));
    final invite = await host.start(const HostConfig());
    expect(invite.hasLan, false);
    expect(invite.nearbyName, isNotNull);
    // survives the QR round trip
    final scanned = RoomInvite.parse(invite.toString());

    final cp = net.createPlatform();
    final client = RoomClient(transport: NearbyClientTransport(cp));
    final creds = await client.join(
        invite: scanned, profile: _profile, clientInstanceId: 'i1');
    expect(creds.nearbyName, invite.nearbyName);
    expect(creds.hosts, isEmpty);
    final restored = RoomCredentials.fromJson(creds.toJson());
    expect(restored.nearbyName, invite.nearbyName);

    net.dropLink(hp, cp);
    await pump();
    final again = await client.resume(restored);
    expect(again.playerId, creds.playerId);
    expect(again.nearbyName, invite.nearbyName);
    expect(client.current.status, ConnectionStatus.connected);
    await client.dispose();
    await host.dispose();
  });

  test('composite room: guests on Nearby and on LAN share one room', () async {
    final nnet = FakeNearbyNetwork();
    final mnet = MemoryNetwork();
    final host = RoomHost(
        transport: CompositeHostTransport({
          'nb': NearbyHostTransport(nnet.createPlatform()),
          'ws': mnet.createHost('10.0.0.5'),
        }),
        registry: GameRegistry([TurnGameModule()]));
    final invite = await host.start(const HostConfig());
    expect(invite.hosts, ['10.0.0.5']);
    expect(invite.nearbyName, isNotNull);

    RoomClient guest(NearbyPlatform p) => RoomClient(
        transport: FallbackClientTransport([
          ClientRoute(
              name: 'nearby',
              transport: NearbyClientTransport(p),
              canHandle: (t) => t.nearbyName != null,
              timeout: const Duration(milliseconds: 200)),
          ClientRoute(
              name: 'lan',
              transport: mnet.createClient(),
              canHandle: (t) => t.hosts.isNotEmpty),
        ]));

    final a = guest(nnet.createPlatform());
    final b = guest(nnet.createPlatform(available: false));
    await a.join(invite: invite, profile: _profile, clientInstanceId: 'a');
    final bc = await b.join(
        invite: invite,
        profile: const PlayerProfile(nickname: 'bob', avatarId: 'avatar-2'),
        clientInstanceId: 'b');
    await pump();
    expect(host.snapshot.players.map((p) => p.nickname).toSet(),
        {'ann', 'bob'});
    // LAN guest resume keeps the nearby name and pins the working LAN host
    expect(bc.nearbyName, invite.nearbyName);
    await a.dispose();
    await b.dispose();
    await host.dispose();
  });

  test('credentials without any route are rejected', () {
    expect(
        () => RoomCredentials.fromJson({
              'roomId': 'r',
              'playerId': 'p',
              'reconnectToken': 't',
              'clientInstanceId': 'i',
              'hosts': <String>[],
              'port': 0,
              'secure': false,
            }),
        throwsFormatException);
  });
}
