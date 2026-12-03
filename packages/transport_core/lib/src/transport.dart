import 'dart:async';

/// Transport layer contracts. A transport moves opaque UTF-8 text frames and
/// knows NOTHING about rooms, players or game rules.
///
/// The spec's single "Transport" capability list is split by role:
/// * host side:   startHost, stopHost, sendToPeer, broadcast,
///                connectionEvents, incomingMessages, dispose
/// * client side: connect, disconnect, send, incomingMessages,
///                connectionState, dispose
///
/// Future transports (Nearby Connections, WebRTC) implement the same two
/// interfaces. Peers are identified by opaque, transport-assigned [PeerId]s;
/// a reconnecting device ALWAYS gets a new PeerId.
typedef PeerId = String;

enum TransportConnectionState {
  idle,
  connecting,
  connected,
  reconnecting,
  disconnected,
}

/// Configuration for starting a host.
class HostConfig {
  const HostConfig({
    this.port = 0,
    this.maxConnections = 12,
    this.maxFrameBytes = 64 * 1024,
    this.maxMessagesPerSecond = 30,
    this.secure = false,
    this.bindLoopbackOnly = false,
  });

  /// 0 = pick any free port.
  final int port;

  /// Hard cap on simultaneous peer connections (players + spare for
  /// reconnect overlap). Extra connections are refused at accept time.
  final int maxConnections;

  /// Frames larger than this are dropped and the peer is closed
  /// ([PeerCloseReason.tooLarge]; WebSocket uses close code 1009).
  /// Clients have their own, separate limit (e.g. Nearby client: 1 MiB).
  final int maxFrameBytes;

  /// Token bucket rate per peer. Exceeding peers get closed (1008).
  final int maxMessagesPerSecond;

  /// Use TLS with an ephemeral self-signed certificate (fingerprint pinned).
  final bool secure;

  /// Bind only 127.0.0.1 (tests).
  final bool bindLoopbackOnly;
}

/// Where a started host can be reached.
class HostEndpoint {
  const HostEndpoint({
    required this.addresses,
    required this.port,
    required this.secure,
    this.certFingerprint,
    this.nearbyName,
  });

  /// Candidate LAN IPv4 addresses, best first (wifi/hotspot before others).
  /// Empty when the host is reachable only through a non-IP transport.
  final List<String> addresses;
  final int port;
  final bool secure;

  /// SHA-256 hex of the DER certificate when [secure].
  final String? certFingerprint;

  /// Rendezvous name advertised over Nearby Connections, when available.
  final String? nearbyName;

  HostEndpoint copyWith({
    List<String>? addresses,
    int? port,
    bool? secure,
    String? certFingerprint,
    String? nearbyName,
  }) =>
      HostEndpoint(
        addresses: addresses ?? this.addresses,
        port: port ?? this.port,
        secure: secure ?? this.secure,
        certFingerprint: certFingerprint ?? this.certFingerprint,
        nearbyName: nearbyName ?? this.nearbyName,
      );
}

/// Target for a client connection.
class ConnectTarget {
  const ConnectTarget({
    required this.hosts,
    required this.port,
    this.secure = false,
    this.certFingerprint,
    this.timeout = const Duration(seconds: 5),
    this.nearbyName,
  });

  /// Candidate addresses; implementation tries them (in parallel or order)
  /// and keeps the first that succeeds. May be empty for Nearby-only rooms.
  final List<String> hosts;
  final int port;
  final bool secure;
  final String? certFingerprint;
  final Duration timeout;

  /// Nearby Connections rendezvous name of the host (endpoint info), if any.
  final String? nearbyName;

  ConnectTarget copyWith({
    List<String>? hosts,
    int? port,
    bool? secure,
    String? certFingerprint,
    Duration? timeout,
    String? nearbyName,
  }) =>
      ConnectTarget(
        hosts: hosts ?? this.hosts,
        port: port ?? this.port,
        secure: secure ?? this.secure,
        certFingerprint: certFingerprint ?? this.certFingerprint,
        timeout: timeout ?? this.timeout,
        nearbyName: nearbyName ?? this.nearbyName,
      );
}

/// Why a peer connection closed.
enum PeerCloseReason {
  normal,
  remoteClosed,
  timeout,
  tooLarge,
  rateLimited,
  serverFull,
  error,
  hostStopped,
}

sealed class PeerConnectionEvent {
  const PeerConnectionEvent(this.peerId);
  final PeerId peerId;
}

class PeerConnected extends PeerConnectionEvent {
  const PeerConnected(super.peerId, {this.remoteAddress});
  final String? remoteAddress;
}

class PeerDisconnected extends PeerConnectionEvent {
  const PeerDisconnected(super.peerId, this.reason);
  final PeerCloseReason reason;
}

class IncomingMessage {
  const IncomingMessage(this.peerId, this.text);
  final PeerId peerId;
  final String text;
}

/// Host side transport.
abstract class HostTransport {
  /// Starts listening. Throws [TransportException] if it cannot bind.
  Future<HostEndpoint> startHost(HostConfig config);

  /// Closes all peers ([PeerCloseReason.hostStopped]) and the listener.
  Future<void> stopHost();

  bool get isRunning;

  /// Sends to one peer. Silently ignored if the peer is gone.
  void sendToPeer(PeerId peer, String text);

  /// Sends to every connected peer except [except].
  void broadcast(String text, {Set<PeerId> except = const {}});

  /// Closes one peer connection.
  Future<void> disconnectPeer(PeerId peer,
      {PeerCloseReason reason = PeerCloseReason.normal});

  Stream<PeerConnectionEvent> get connectionEvents;
  Stream<IncomingMessage> get incomingMessages;

  Future<void> dispose();
}

/// Client side transport (one connection to one host).
abstract class ClientTransport {
  /// Connects. Throws [TransportException] with a specific [TransportFailure].
  Future<void> connect(ConnectTarget target);

  Future<void> disconnect();

  /// Throws [TransportException] if not connected.
  void send(String text);

  TransportConnectionState get state;
  Stream<TransportConnectionState> get connectionState;
  Stream<String> get incomingMessages;

  /// Address that actually worked in the last successful [connect].
  String? get connectedHost;

  Future<void> dispose();
}

enum TransportFailure {
  bindFailed,
  timeout,
  unreachable,
  refused,
  certificateMismatch,
  permissionDenied,
  notConnected,
  closed,
}

class TransportException implements Exception {
  const TransportException(this.failure, [this.detail = '']);
  final TransportFailure failure;
  final String detail;
  @override
  String toString() => 'TransportException(${failure.name}: $detail)';
}
