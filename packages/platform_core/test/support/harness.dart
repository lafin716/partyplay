import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';
import 'package:game_core/game_core.dart';

import 'turn_game.dart';

export 'turn_game.dart';

/// Wires one RoomHost and any number of RoomClients over MemoryNetwork.
/// Time is fake: call [advance] then drive [RoomHost.tick]/[RoomClient.tick].
class Harness {
  Harness({
    this.maxPlayers = 8,
    this.timings = const RoomTimings(),
    List<GameModule>? games,
  }) : registry = GameRegistry(games ?? [TurnGameModule()]);

  final int maxPlayers;
  final RoomTimings timings;
  final GameRegistry registry;
  final MemoryNetwork net = MemoryNetwork();
  final List<RoomClient> clients = [];

  int now = 1000000;
  int clock() => now;

  void advance(int ms) => now += ms;

  late final MemoryHostTransport hostTransport = net.createHost('10.0.0.5');
  late final RoomHost host = RoomHost(
    transport: hostTransport,
    registry: registry,
    maxPlayers: maxPlayers,
    timings: timings,
    clock: clock,
  );
  late RoomInvite invite;

  Future<void> startRoom({HostConfig config = const HostConfig()}) async {
    invite = await host.start(config);
    await pump();
  }

  /// Lets queued microtasks and the host command queue drain.
  Future<void> pump([int rounds = 20]) async {
    for (var i = 0; i < rounds; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  RoomClient newClient() {
    final c = RoomClient(
      transport: net.createClient(),
      timings: timings,
      clock: clock,
    );
    clients.add(c);
    return c;
  }

  Future<RoomClient> join(
    String nickname, {
    String? instance,
    String? hostSecret,
    RoomInvite? inviteOverride,
  }) async {
    final c = newClient();
    await c.join(
      invite: inviteOverride ?? invite,
      profile: PlayerProfile(nickname: nickname, avatarId: 'avatar-1'),
      clientInstanceId: instance ?? 'inst-$nickname',
      hostSecret: hostSecret,
    );
    await pump();
    return c;
  }

  Future<void> dispose() async {
    for (final c in clients) {
      await c.dispose();
    }
    await host.dispose();
  }
}

/// Raw transport client for sending hand-crafted frames to the host.
class RawPeer {
  RawPeer(this.h) : transport = h.net.createClient();
  final Harness h;
  final MemoryClientTransport transport;
  final List<Envelope> inbox = [];

  Future<void> connect() async {
    await transport.connect(ConnectTarget(
      hosts: h.invite.hosts,
      port: h.invite.port,
    ));
    transport.incomingMessages.listen((t) {
      final r = const EnvelopeCodec().decode(t);
      if (r is DecodeOk) inbox.add(r.envelope);
    });
    await h.pump();
  }

  void sendText(String text) => transport.send(text);

  void sendEnvelope(Envelope e) => transport.send(e.encode());

  List<Envelope> ofType(MessageType t) =>
      inbox.where((e) => e.messageType == t).toList();
}
