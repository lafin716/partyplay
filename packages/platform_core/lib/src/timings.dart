/// All room timing knobs in one place. Production uses the defaults; tests
/// pass shorter values or drive ticks manually.
class RoomTimings {
  const RoomTimings({
    this.heartbeatInterval = const Duration(seconds: 3),
    this.heartbeatTimeout = const Duration(seconds: 10),
    this.reconnectGrace = const Duration(seconds: 60),
    this.joinTokenTtl = const Duration(minutes: 30),
    this.commandTimeout = const Duration(seconds: 5),
    this.commandMaxAttempts = 3,
    this.handshakeTimeout = const Duration(seconds: 10),
    this.reconnectBackoffMin = const Duration(seconds: 1),
    this.reconnectBackoffMax = const Duration(seconds: 8),
    this.tickInterval = const Duration(seconds: 1),
  });

  /// Client sends PING this often.
  final Duration heartbeatInterval;

  /// No traffic from the peer for this long => connection considered lost.
  final Duration heartbeatTimeout;

  /// How long a lost player may reconnect before being removed (lobby) or
  /// the running game is aborted.
  final Duration reconnectGrace;

  /// Lifetime of the join token shown in the QR code.
  final Duration joinTokenTtl;

  /// Client resends an unanswered command (same commandId) after this.
  final Duration commandTimeout;

  /// Total send attempts per command before the client gives up.
  final int commandMaxAttempts;

  /// Max wait for JOIN_/RECONNECT_ responses.
  final Duration handshakeTimeout;

  final Duration reconnectBackoffMin;
  final Duration reconnectBackoffMax;

  /// Period of the internal timer that calls tick() (host sweep / client
  /// heartbeat). Only used when timers are started automatically.
  final Duration tickInterval;
}
