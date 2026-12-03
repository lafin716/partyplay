import 'package:flutter/foundation.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';
import 'package:transport_nearby/transport_nearby.dart';
import 'package:transport_websocket/transport_websocket.dart';

/// Which transport the app's room layer uses. The real app uses the LAN
/// WebSocket transport; tests swap in the in-memory one.
abstract class RoomNetwork {
  HostTransport createHostTransport();
  ClientTransport createClientTransport();
  HostConfig hostConfig();

  /// Invite the host device's own client uses for its loopback join.
  RoomInvite loopbackInvite(RoomInvite invite);

  /// Whether guests must refuse plain `ws` invites (release builds).
  bool get requireSecureInvites;
}

/// LAN WebSocket. Release builds always use wss with a pinned ephemeral
/// certificate (ADR-0004); debug/profile builds use plain ws unless
/// [forceSecure] is set.
class LanRoomNetwork implements RoomNetwork {
  LanRoomNetwork({bool forceSecure = false})
      : secure = kReleaseMode || forceSecure;

  final bool secure;

  @override
  HostTransport createHostTransport() => LanWebSocketHostTransport();

  @override
  ClientTransport createClientTransport() => LanWebSocketClientTransport();

  @override
  HostConfig hostConfig() => HostConfig(secure: secure);

  /// A release client never downgrades to plain ws, even if handed an
  /// `s=ws` QR (T15 finding); the fingerprint is required by the parser.
  @override
  bool get requireSecureInvites => kReleaseMode;

  /// The host binds every IPv4 interface, so its own client goes through
  /// 127.0.0.1. The certificate fingerprint is still pinned.
  @override
  RoomInvite loopbackInvite(RoomInvite invite) => RoomInvite(
        protocolVersion: invite.protocolVersion,
        roomId: invite.roomId,
        hosts: const ['127.0.0.1'],
        port: invite.port,
        joinToken: invite.joinToken,
        maxPlayers: invite.maxPlayers,
        secure: invite.secure,
        certFingerprint: invite.certFingerprint,
      );
}

/// Nearby Connections first, LAN WebSocket as fallback (ADR-0007).
///
/// The host runs three routes at once: `nb` (Nearby advertising), `ws`
/// (LAN WebSocket, same policy as [LanRoomNetwork]) and `lo`, an in-process
/// loopback for the host device's own player. `lo` is never advertised, so
/// the host can play even when it has no Wi-Fi address (Nearby-only room).
/// The room fails to open only when neither `nb` nor `ws` starts.
///
/// Guests try Nearby when the QR carries a nearby name, then the LAN
/// addresses. The host's own client only ever uses `lo`.
class NearbyRoomNetwork implements RoomNetwork {
  NearbyRoomNetwork({
    required NearbyPlatform platform,
    RoomNetwork? lan,
    this.nearbyTimeout = const Duration(seconds: 12),
  })  : _platform = platform,
        _lan = lan ?? LanRoomNetwork();

  final NearbyPlatform _platform;
  final RoomNetwork _lan;
  final Duration nearbyTimeout;

  /// Pseudo address of the loopback route (never parsed from a QR: the
  /// invite parser only accepts IPv4 literals).
  static const loopbackAddress = 'loopback';

  final MemoryNetwork _loopNet = MemoryNetwork();
  MemoryHostTransport? _loopHost;

  /// The last host transport created (diagnostics: `startErrors`).
  CompositeHostTransport? lastHost;

  /// The last guest transport created (diagnostics: route, `lastErrors`).
  FallbackClientTransport? lastClient;

  @override
  bool get requireSecureInvites => _lan.requireSecureInvites;

  @override
  HostConfig hostConfig() => _lan.hostConfig();

  @override
  HostTransport createHostTransport() {
    final lo = _loopNet.createHost(loopbackAddress);
    _loopHost = lo;
    return lastHost = CompositeHostTransport({
      'nb': NearbyHostTransport(_platform),
      'ws': _lan.createHostTransport(),
      'lo': lo,
    }, localRoutes: const {'lo'});
  }

  @override
  ClientTransport createClientTransport() =>
      lastClient = FallbackClientTransport([
        ClientRoute(
          name: 'loopback',
          transport: _loopNet.createClient(),
          canHandle: (t) => t.hosts.contains(loopbackAddress),
        ),
        ClientRoute(
          name: 'nearby',
          transport: NearbyClientTransport(_platform),
          canHandle: (t) => t.nearbyName != null,
          timeout: nearbyTimeout,
        ),
        ClientRoute(
          name: 'lan',
          transport: _lan.createClientTransport(),
          canHandle: (t) =>
              t.hosts.isNotEmpty && !t.hosts.contains(loopbackAddress),
        ),
      ]);

  @override
  RoomInvite loopbackInvite(RoomInvite invite) {
    final lo = _loopHost;
    if (lo == null) throw StateError('no host transport');
    return RoomInvite(
      protocolVersion: invite.protocolVersion,
      roomId: invite.roomId,
      hosts: const [loopbackAddress],
      port: lo.port,
      joinToken: invite.joinToken,
      maxPlayers: invite.maxPlayers,
      secure: false,
    );
  }
}

/// In-memory network for widget/unit tests. Host and clients created from
/// the same instance can talk to each other.
class MemoryRoomNetwork implements RoomNetwork {
  MemoryRoomNetwork([MemoryNetwork? network])
      : network = network ?? MemoryNetwork();

  final MemoryNetwork network;

  /// Every host transport created so far (tests use it to simulate a crash).
  final List<MemoryHostTransport> hosts = [];

  @override
  bool get requireSecureInvites => false;

  @override
  HostTransport createHostTransport() {
    final h = network.createHost('192.168.0.${10 + hosts.length}');
    hosts.add(h);
    return h;
  }

  @override
  ClientTransport createClientTransport() => network.createClient();

  @override
  HostConfig hostConfig() => const HostConfig();

  @override
  RoomInvite loopbackInvite(RoomInvite invite) => invite;
}
