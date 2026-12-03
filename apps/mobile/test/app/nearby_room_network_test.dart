import 'package:flutter_test/flutter_test.dart';
import 'package:game_core/game_core.dart';
import 'package:game_dummy/game_dummy.dart';
import 'package:partyplay/app/room/room_network.dart';
import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_nearby/testing.dart';

const _p = PlayerProfile(nickname: 'ann', avatarId: '1');

/// One "device": its own Nearby radio, LAN shared through [lan].
NearbyRoomNetwork _device(FakeNearbyNetwork air, MemoryNetwork lan,
        {bool nearby = true}) =>
    NearbyRoomNetwork(
      platform: air.createPlatform(available: nearby),
      lan: MemoryRoomNetwork(lan),
      nearbyTimeout: const Duration(milliseconds: 300),
    );

Future<(RoomHost, RoomInvite, RoomClient)> _openRoom(
    NearbyRoomNetwork dev) async {
  final host = RoomHost(
      transport: dev.createHostTransport(),
      registry: GameRegistry([CountdownGameModule()]));
  final invite = await host.start(dev.hostConfig());
  final self = RoomClient(transport: dev.createClientTransport());
  await self.join(
      invite: dev.loopbackInvite(invite),
      profile: _p,
      clientInstanceId: 'host',
      hostSecret: host.hostSecret);
  return (host, invite, self);
}

void main() {
  test('host plays over loopback; QR carries Nearby + LAN; guest uses Nearby',
      () async {
    final air = FakeNearbyNetwork();
    final lan = MemoryNetwork();
    final hostDev = _device(air, lan);
    final (host, invite, self) = await _openRoom(hostDev);
    expect(hostDev.lastClient!.activeRoute, 'loopback');
    expect(invite.nearbyName, isNotNull);
    expect(invite.hasLan, true);
    expect(invite.hosts, isNot(contains(NearbyRoomNetwork.loopbackAddress)));

    final guestDev = _device(air, lan);
    final guest = RoomClient(transport: guestDev.createClientTransport());
    await guest.join(
        invite: RoomInvite.parse(invite.toString()),
        profile: const PlayerProfile(nickname: 'bo', avatarId: '2'),
        clientInstanceId: 'g1');
    expect(guestDev.lastClient!.activeRoute, 'nearby');
    await guest.dispose();
    await self.dispose();
    await host.dispose();
  });

  test('guest without Nearby falls back to the LAN route', () async {
    final air = FakeNearbyNetwork();
    final lan = MemoryNetwork();
    final (host, invite, self) = await _openRoom(_device(air, lan));
    final guestDev = _device(air, lan, nearby: false);
    final guest = RoomClient(transport: guestDev.createClientTransport());
    await guest.join(
        invite: RoomInvite.parse(invite.toString()),
        profile: const PlayerProfile(nickname: 'bo', avatarId: '2'),
        clientInstanceId: 'g1');
    expect(guestDev.lastClient!.activeRoute, 'lan');
    expect(guestDev.lastClient!.lastErrors.keys, ['nearby']);
    await guest.dispose();
    await self.dispose();
    await host.dispose();
  });

  test('no Wi-Fi: Nearby-only room still lets the host play', () async {
    final air = FakeNearbyNetwork();
    final dev = NearbyRoomNetwork(
        platform: air.createPlatform(), lan: _NoLan(MemoryNetwork()));
    final (host, invite, self) = await _openRoom(dev);
    expect(invite.hasLan, false);
    expect(dev.lastHost!.startErrors.keys, ['ws']);
    expect(self.current.status, ConnectionStatus.connected);
    await self.dispose();
    await host.dispose();
  });

  test('neither Nearby nor LAN: opening the room fails', () async {
    final air = FakeNearbyNetwork();
    final dev = NearbyRoomNetwork(
        platform: air.createPlatform(available: false),
        lan: _NoLan(MemoryNetwork()));
    final host = RoomHost(
        transport: dev.createHostTransport(),
        registry: GameRegistry([CountdownGameModule()]));
    await expectLater(host.start(dev.hostConfig()), throwsA(anything));
    await host.dispose();
  });
}

/// LAN that cannot bind (no Wi-Fi/hotspot address).
class _NoLan extends MemoryRoomNetwork {
  _NoLan(super.network);
  @override
  HostTransport createHostTransport() => _FailHost(super.createHostTransport());
}

class _FailHost implements HostTransport {
  _FailHost(this._inner);
  final HostTransport _inner;
  @override
  Future<HostEndpoint> startHost(HostConfig config) async =>
      throw const TransportException(TransportFailure.unreachable, 'no LAN');
  @override
  Future<void> dispose() => _inner.dispose();
  @override
  Future<void> stopHost() async {}
  @override
  bool get isRunning => false;
  @override
  Stream<PeerConnectionEvent> get connectionEvents => const Stream.empty();
  @override
  Stream<IncomingMessage> get incomingMessages => const Stream.empty();
  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {}
  @override
  void sendToPeer(PeerId peerId, String text) {}
  @override
  Future<void> disconnectPeer(PeerId peerId,
      {PeerCloseReason reason = PeerCloseReason.normal}) async {}
}
