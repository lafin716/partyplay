import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:transport_core/transport_core.dart';

import 'framing.dart';
import 'nearby_platform.dart';

/// Host side over Google Nearby Connections (P2P_STAR / .star).
///
/// Advertises a random rendezvous name (returned as [HostEndpoint.nearbyName],
/// which goes into the QR invite). Every incoming connection is accepted
/// up to [HostConfig.maxConnections]; authorization happens at the app layer
/// (joinToken / reconnectToken), exactly like the WebSocket transport.
class NearbyHostTransport implements HostTransport {
  NearbyHostTransport(this._platform,
      {Random? random, this.pendingTimeout = const Duration(seconds: 20)})
      : _random = random ?? Random.secure();

  /// An accepted connection that never reports a [ConnectionResult] (lost
  /// native event, aborted iOS verification) is dropped after this, so it
  /// cannot hold a connection slot forever.
  final Duration pendingTimeout;

  final NearbyPlatform _platform;
  final Random _random;
  final _events = StreamController<PeerConnectionEvent>.broadcast();
  final _incoming = StreamController<IncomingMessage>.broadcast();
  final Map<String, Timer> _pending = {};
  final Map<String, _Peer> _byEndpoint = {};
  final Map<PeerId, _Peer> _byPeer = {};
  StreamSubscription<NearbyEvent>? _sub;
  HostConfig _config = const HostConfig();
  bool _running = false;
  int _seq = 0;

  @override
  bool get isRunning => _running;

  @override
  Future<HostEndpoint> startHost(HostConfig config) async {
    if (_running) throw StateError('already running');
    _config = config;
    try {
      if (!await _platform.isAvailable()) {
        throw const TransportException(
            TransportFailure.bindFailed, 'nearby unavailable');
      }
      if (!await _platform.ensurePermissions()) {
        throw const TransportException(
            TransportFailure.permissionDenied, 'nearby permissions denied');
      }
    } on NearbyPlatformException catch (e) {
      throw _map(e);
    }
    final name = _newName();
    _sub = _platform.events.listen(_onEvent);
    try {
      await _platform.startAdvertising(name);
    } on NearbyPlatformException catch (e) {
      await _sub?.cancel();
      _sub = null;
      throw _map(e);
    }
    _running = true;
    return HostEndpoint(
        addresses: const [], port: 0, secure: false, nearbyName: name);
  }

  static TransportException _map(NearbyPlatformException e) =>
      TransportException(
          e.code == NearbyErrorCode.permissionDenied
              ? TransportFailure.permissionDenied
              : TransportFailure.bindFailed,
          'nearby ${e.code}');

  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';

  String _newName() =>
      'PP${List.generate(10, (_) => _alphabet[_random.nextInt(_alphabet.length)]).join()}';

  void _onEvent(NearbyEvent ev) {
    if (!_running) return;
    switch (ev) {
      case ConnectionInitiated():
        if (!ev.incoming || _byEndpoint.containsKey(ev.endpointId)) return;
        if (_pending.length + _byEndpoint.length >= _config.maxConnections) {
          unawaited(
              _platform.rejectConnection(ev.endpointId).catchError((_) {}));
          return;
        }
        final id = ev.endpointId;
        _pending[id] = Timer(pendingTimeout, () {
          if (_pending.remove(id) == null) return;
          unawaited(_platform.disconnect(id).catchError((_) {}));
        });
        unawaited(_platform.acceptConnection(id).catchError((_) {
          _pending.remove(id)?.cancel();
        }));
      case ConnectionResult():
        final t = _pending.remove(ev.endpointId);
        t?.cancel();
        final wasPending = t != null;
        if (!ev.success) return;
        if (!wasPending) {
          unawaited(_platform.disconnect(ev.endpointId).catchError((_) {}));
          return;
        }
        final peer = _Peer('nb${++_seq}', ev.endpointId, _config);
        _byEndpoint[peer.endpointId] = peer;
        _byPeer[peer.peerId] = peer;
        _events.add(PeerConnected(peer.peerId,
            remoteAddress: 'nearby:${ev.endpointId}'));
      case EndpointDisconnected():
        _pending.remove(ev.endpointId)?.cancel();
        final peer = _byEndpoint[ev.endpointId];
        if (peer != null) _drop(peer, PeerCloseReason.remoteClosed);
      case PayloadReceived():
        final peer = _byEndpoint[ev.endpointId];
        if (peer == null) return;
        // One token per message (charged on its first chunk), so a large
        // frame split into several payloads is not over-counted. Chunks per
        // message are bounded by maxFrameBytes in the assembler.
        if (_isFirstChunk(ev.bytes) && !peer.bucket.take()) {
          unawaited(
              disconnectPeer(peer.peerId, reason: PeerCloseReason.rateLimited));
          return;
        }
        final String? text;
        try {
          text = peer.assembler.add(ev.bytes);
        } on FrameError catch (e) {
          unawaited(disconnectPeer(peer.peerId,
              reason: e.kind == FrameErrorKind.tooLarge
                  ? PeerCloseReason.tooLarge
                  : PeerCloseReason.error));
          return;
        }
        if (text != null) _incoming.add(IncomingMessage(peer.peerId, text));
      case EndpointFound():
      case EndpointLost():
        return;
    }
  }

  static bool _isFirstChunk(Uint8List b) =>
      b.length < kChunkHeaderBytes ||
      ByteData.sublistView(b).getUint16(5) == 0;

  void _drop(_Peer peer, PeerCloseReason reason) {
    if (!peer.alive) return;
    peer.alive = false;
    _byEndpoint.remove(peer.endpointId);
    _byPeer.remove(peer.peerId);
    _events.add(PeerDisconnected(peer.peerId, reason));
  }

  @override
  void sendToPeer(PeerId peerId, String text) {
    final peer = _byPeer[peerId];
    if (peer == null || !peer.alive) return;
    final chunks = peer.encoder.encode(text);
    peer.sendChain = peer.sendChain.then((_) async {
      for (final c in chunks) {
        if (!peer.alive) return;
        await _platform.sendBytes(peer.endpointId, c);
      }
    }).catchError((Object _) {
      if (peer.alive) {
        unawaited(disconnectPeer(peer.peerId, reason: PeerCloseReason.error));
      }
    });
  }

  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {
    for (final id in _byPeer.keys.toList()) {
      if (!except.contains(id)) sendToPeer(id, text);
    }
  }

  @override
  Future<void> disconnectPeer(PeerId peerId,
      {PeerCloseReason reason = PeerCloseReason.normal}) async {
    final peer = _byPeer[peerId];
    if (peer == null) return;
    // Android does not report onDisconnected for a local disconnect, so the
    // event is emitted here for both platforms.
    _drop(peer, reason);
    try {
      await _platform.disconnect(peer.endpointId);
    } catch (_) {}
  }

  @override
  Future<void> stopHost() async {
    if (!_running) return;
    _running = false;
    await _sub?.cancel();
    _sub = null;
    for (final p in _byPeer.values.toList()) {
      _drop(p, PeerCloseReason.hostStopped);
    }
    for (final t in _pending.values) {
      t.cancel();
    }
    _pending.clear();
    try {
      await _platform.stopAdvertising();
    } catch (_) {}
    try {
      await _platform.stopAll();
    } catch (_) {}
  }

  @override
  Stream<PeerConnectionEvent> get connectionEvents => _events.stream;

  @override
  Stream<IncomingMessage> get incomingMessages => _incoming.stream;

  @override
  Future<void> dispose() async {
    await stopHost();
    await _events.close();
    await _incoming.close();
  }
}

class _Peer {
  _Peer(this.peerId, this.endpointId, HostConfig config)
      : assembler = FrameAssembler(maxFrameBytes: config.maxFrameBytes),
        bucket = TokenBucket(config.maxMessagesPerSecond);
  final PeerId peerId;
  final String endpointId;
  final FrameAssembler assembler;
  final FrameEncoder encoder = FrameEncoder();
  final TokenBucket bucket;
  Future<void> sendChain = Future<void>.value();
  bool alive = true;
}

/// Per-peer payload rate limit: burst = [rate], continuous refill.
class TokenBucket {
  TokenBucket(this.rate) : _tokens = rate.toDouble();
  final int rate;
  double _tokens;
  final Stopwatch _sw = Stopwatch()..start();
  int _last = 0;

  bool take() {
    final now = _sw.elapsedMicroseconds;
    _tokens = min(rate.toDouble(), _tokens + (now - _last) * rate / 1e6);
    _last = now;
    if (_tokens < 1) return false;
    _tokens -= 1;
    return true;
  }
}
