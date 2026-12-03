import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:transport_core/transport_core.dart';

import 'byte_capped_socket.dart';
import 'network_interface_selector.dart';
import 'tls_identity.dart';

/// Host side of the LAN transport: one HTTP server exposing `/ws`.
///
/// * `ws://` by default; `wss://` with an ephemeral pinned certificate when
///   [HostConfig.secure] is set.
/// * Peer ids are random 128-bit hex strings, unique for the lifetime of this
///   instance.
/// * Enforced per connection before parsing: inbound byte budget
///   ([ByteBudget]; socket destroyed on overdraw).
/// * Enforced per peer: frame size (UTF-8 bytes, close 1009), message rate
///   (token bucket, close 1008), text-only frames (binary closes 1003).
/// * The server-side WebSocket ping (5 s) detects dead sockets; the app-level
///   heartbeat lives in platform_core.
class LanWebSocketHostTransport implements HostTransport {
  LanWebSocketHostTransport();

  static const String wsPath = '/ws';
  static const Duration pingInterval = Duration(seconds: 5);

  final Random _random = Random.secure();
  final Set<PeerId> _issuedIds = {};
  final Map<PeerId, _Peer> _peers = {};
  final _events = StreamController<PeerConnectionEvent>.broadcast();
  final _incoming = StreamController<IncomingMessage>.broadcast();

  HttpServer? _server;
  HostConfig _config = const HostConfig();
  int _pendingUpgrades = 0;

  @override
  bool get isRunning => _server != null;

  @override
  Stream<PeerConnectionEvent> get connectionEvents => _events.stream;

  @override
  Stream<IncomingMessage> get incomingMessages => _incoming.stream;

  @override
  Future<HostEndpoint> startHost(HostConfig config) async {
    if (_server != null) {
      throw const TransportException(
          TransportFailure.bindFailed, 'host already running');
    }
    final loopback = config.bindLoopbackOnly;
    final TlsIdentity? identity = config.secure ? TlsIdentity.generate() : null;

    // Resolve addresses before binding so a device with no LAN address fails
    // fast with a reason the UI can show.
    List<String> addresses;
    if (loopback) {
      addresses = const ['127.0.0.1'];
    } else {
      final local = await NetworkInterfaceSelector.listLocalIpv4();
      addresses = NetworkInterfaceSelector.rank(local);
      if (addresses.isEmpty) {
        throw TransportException(
          TransportFailure.unreachable,
          'no LAN IPv4 address: ${NetworkInterfaceSelector.diagnose(local).name}',
        );
      }
    }

    final bindAddress =
        loopback ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4;
    // Sockets are byte-capped before HTTP/WebSocket parsing (see
    // ByteCappedSocket): dart:io buffers whole frames with no size option.
    final budget = ByteBudget.forFrameLimit(config.maxFrameBytes);
    final HttpServer server;
    try {
      final ByteCappedServerSocket capped;
      if (identity == null) {
        final ss = await ServerSocket.bind(bindAddress, config.port);
        capped = ByteCappedServerSocket(ss,
            address: ss.address, port: ss.port, close: ss.close, budget: budget);
      } else {
        final ss = await SecureServerSocket.bind(
            bindAddress, config.port, identity.securityContext);
        capped = ByteCappedServerSocket(ss,
            address: ss.address, port: ss.port, close: ss.close, budget: budget);
      }
      server = HttpServer.listenOn(capped);
    } on SocketException catch (e) {
      throw TransportException(TransportFailure.bindFailed, e.message);
    }

    _config = config;
    _server = server;
    server.listen(_onRequest, onError: (Object _) {
      // Failed TLS handshakes and malformed requests from strangers are not
      // peer events; they are dropped here.
    });

    return HostEndpoint(
      addresses: addresses,
      port: server.port,
      secure: config.secure,
      certFingerprint: identity?.fingerprint,
    );
  }

  void _onRequest(HttpRequest request) {
    if (request.uri.path != wsPath) {
      _reject(request, HttpStatus.notFound);
      return;
    }
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      _reject(request, HttpStatus.badRequest);
      return;
    }
    // Counting in-flight upgrades keeps the cap honest under bursts.
    if (_peers.length + _pendingUpgrades >= _config.maxConnections) {
      _reject(request, HttpStatus.serviceUnavailable);
      return;
    }
    unawaited(_acceptPeer(request));
  }

  Future<void> _acceptPeer(HttpRequest request) async {
    _pendingUpgrades++;
    final WebSocket socket;
    try {
      socket = await WebSocketTransformer.upgrade(request);
    } on Exception {
      // Client vanished during the handshake; no peer was ever created.
      return;
    } finally {
      _pendingUpgrades--;
    }
    if (!isRunning) {
      unawaited(socket.close(1001, 'hostStopped').catchError((_) {}));
      return;
    }

    final peer = _Peer(
      id: _newPeerId(),
      socket: socket,
      remoteAddress: request.connectionInfo?.remoteAddress.address,
      maxMessagesPerSecond: _config.maxMessagesPerSecond,
    );
    socket.pingInterval = pingInterval;
    _peers[peer.id] = peer;
    _events.add(PeerConnected(peer.id, remoteAddress: peer.remoteAddress));

    socket.listen(
      (data) => _onFrame(peer, data),
      onDone: () => _dropPeer(peer, PeerCloseReason.remoteClosed),
      onError: (Object _) => _kickPeer(peer, PeerCloseReason.error),
      cancelOnError: true,
    );
  }

  void _onFrame(_Peer peer, Object? data) {
    if (peer.closed) return;
    if (data is! String) {
      _kickPeer(peer, PeerCloseReason.error,
          code: WebSocketStatus.unsupportedData);
      return;
    }
    if (utf8.encode(data).length > _config.maxFrameBytes) {
      _kickPeer(peer, PeerCloseReason.tooLarge);
      return;
    }
    if (!peer.bucket.tryTake()) {
      _kickPeer(peer, PeerCloseReason.rateLimited);
      return;
    }
    _incoming.add(IncomingMessage(peer.id, data));
  }

  @override
  void sendToPeer(PeerId peer, String text) {
    final p = _peers[peer];
    if (p == null || p.closed || p.socket.readyState != WebSocket.open) return;
    p.socket.add(text);
  }

  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {
    for (final id in _peers.keys.toList()) {
      if (!except.contains(id)) sendToPeer(id, text);
    }
  }

  @override
  Future<void> disconnectPeer(PeerId peer,
      {PeerCloseReason reason = PeerCloseReason.normal}) {
    final p = _peers[peer];
    if (p == null) return Future.value();
    return _kickPeer(p, reason);
  }

  @override
  Future<void> stopHost() async {
    final server = _server;
    if (server == null) return;
    _server = null;
    final closing = [
      for (final p in _peers.values.toList())
        _kickPeer(p, PeerCloseReason.hostStopped),
    ];
    await Future.wait(closing).timeout(const Duration(seconds: 2),
        onTimeout: () => const <void>[]);
    await server.close(force: true);
  }

  @override
  Future<void> dispose() async {
    await stopHost();
    await _events.close();
    await _incoming.close();
  }

  PeerId _newPeerId() {
    while (true) {
      final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
      final id = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      if (_issuedIds.add(id)) return id;
    }
  }

  /// Removes the peer and emits its event. Idempotent.
  void _dropPeer(_Peer peer, PeerCloseReason reason) {
    if (peer.closed) return;
    peer.closed = true;
    _peers.remove(peer.id);
    _events.add(PeerDisconnected(peer.id, reason));
  }

  /// Host-initiated close: drops the peer, then sends a close frame. The
  /// returned future completes once the close handshake finishes or fails.
  Future<void> _kickPeer(_Peer peer, PeerCloseReason reason,
      {int? code}) {
    if (peer.closed) return Future.value();
    _dropPeer(peer, reason);
    return peer.socket
        .close(code ?? _closeCodeFor(reason), reason.name)
        .catchError((Object _) {});
  }

  void _reject(HttpRequest request, int status) {
    request.response.statusCode = status;
    unawaited(request.response.close().catchError((Object _) {}));
  }

  static int _closeCodeFor(PeerCloseReason reason) => switch (reason) {
        PeerCloseReason.normal || PeerCloseReason.remoteClosed => 1000,
        PeerCloseReason.timeout || PeerCloseReason.hostStopped => 1001,
        PeerCloseReason.error => 1011,
        PeerCloseReason.tooLarge => WebSocketStatus.messageTooBig,
        PeerCloseReason.rateLimited => WebSocketStatus.policyViolation,
        PeerCloseReason.serverFull => 1013,
      };
}

class _Peer {
  _Peer({
    required this.id,
    required this.socket,
    required this.remoteAddress,
    required int maxMessagesPerSecond,
  }) : bucket = _TokenBucket(maxMessagesPerSecond);

  final PeerId id;
  final WebSocket socket;
  final String? remoteAddress;
  final _TokenBucket bucket;
  bool closed = false;
}

/// Burst capacity equals the per-second rate; tokens refill continuously.
class _TokenBucket {
  _TokenBucket(this._perSecond) : _tokens = _perSecond.toDouble();

  final int _perSecond;
  double _tokens;
  final Stopwatch _clock = Stopwatch()..start();
  int _lastMicros = 0;

  bool tryTake() {
    final now = _clock.elapsedMicroseconds;
    final elapsedSeconds = (now - _lastMicros) / Duration.microsecondsPerSecond;
    _lastMicros = now;
    _tokens = min(_perSecond.toDouble(), _tokens + elapsedSeconds * _perSecond);
    if (_tokens < 1) return false;
    _tokens -= 1;
    return true;
  }
}
