import 'dart:async';

import 'package:transport_core/transport_core.dart';

import 'framing.dart';
import 'nearby_platform.dart';

/// Client side over Google Nearby Connections.
///
/// [connect] discovers the host whose endpoint info equals
/// [ConnectTarget.nearbyName], requests a connection and auto-accepts it
/// (see ADR-0007 for the authToken trade-off). [connectedHost] is always
/// null: there is no IP address to remember for a later resume.
class NearbyClientTransport implements ClientTransport {
  NearbyClientTransport(this._platform,
      {this.endpointInfo = 'PartyPlay', this.maxFrameBytes = 1024 * 1024});

  final NearbyPlatform _platform;

  /// What the host sees as our endpoint info (not used for identity).
  final String endpointInfo;

  /// Upper bound for one reassembled frame from the host.
  final int maxFrameBytes;

  final _incoming = StreamController<String>.broadcast();
  final _stateCtl = StreamController<TransportConnectionState>.broadcast();
  TransportConnectionState _state = TransportConnectionState.idle;
  StreamSubscription<NearbyEvent>? _sub;
  Completer<void>? _connecting;
  String? _targetName;
  String? _endpoint;
  bool _requested = false;
  FrameAssembler? _assembler;
  final FrameEncoder _encoder = FrameEncoder();
  Future<void> _sendChain = Future<void>.value();

  void _set(TransportConnectionState s) {
    if (_state == s) return;
    _state = s;
    if (!_stateCtl.isClosed) _stateCtl.add(s);
  }

  @override
  Future<void> connect(ConnectTarget target) async {
    final name = target.nearbyName;
    if (name == null || name.isEmpty) {
      throw const TransportException(
          TransportFailure.unreachable, 'no nearby name');
    }
    await _teardown();
    _set(TransportConnectionState.connecting);
    try {
      if (!await _platform.isAvailable()) {
        throw const TransportException(
            TransportFailure.unreachable, 'nearby unavailable');
      }
      if (!await _platform.ensurePermissions()) {
        throw const TransportException(
            TransportFailure.permissionDenied, 'nearby permissions denied');
      }
      final done = _connecting = Completer<void>();
      _targetName = name;
      _sub = _platform.events.listen(_onEvent);
      try {
        await _platform.startDiscovery();
      } on NearbyPlatformException catch (e) {
        if (e.code != NearbyErrorCode.alreadyDiscovering) rethrow;
        await _platform.stopDiscovery();
        await _platform.startDiscovery();
      }
      await done.future.timeout(target.timeout);
    } on TimeoutException {
      await _teardown();
      _set(TransportConnectionState.disconnected);
      throw const TransportException(
          TransportFailure.timeout, 'nearby host not reached');
    } on TransportException {
      await _teardown();
      _set(TransportConnectionState.disconnected);
      rethrow;
    } on NearbyPlatformException catch (e) {
      await _teardown();
      _set(TransportConnectionState.disconnected);
      throw TransportException(
          e.code == NearbyErrorCode.permissionDenied
              ? TransportFailure.permissionDenied
              : TransportFailure.unreachable,
          'nearby ${e.code}');
    }
  }

  void _fail(TransportException e) {
    final c = _connecting;
    if (c != null && !c.isCompleted) c.completeError(e);
  }

  void _onEvent(NearbyEvent ev) {
    final connecting = _connecting != null && !_connecting!.isCompleted;
    switch (ev) {
      case EndpointFound():
        if (!connecting || _requested || ev.endpointInfo != _targetName) return;
        _requested = true;
        _endpoint = ev.endpointId;
        unawaited(() async {
          try {
            await _platform.stopDiscovery();
          } catch (_) {}
          try {
            await _platform.requestConnection(ev.endpointId, endpointInfo);
          } on NearbyPlatformException catch (e) {
            _fail(TransportException(
                TransportFailure.unreachable, 'request ${e.code}'));
          }
        }());
      case ConnectionInitiated():
        if (!connecting || ev.endpointId != _endpoint) return;
        unawaited(_platform.acceptConnection(ev.endpointId).catchError((_) {
          _fail(const TransportException(
              TransportFailure.unreachable, 'accept failed'));
        }));
      case ConnectionResult():
        if (!connecting || ev.endpointId != _endpoint) return;
        if (ev.success) {
          // Become connected synchronously so payloads right after the
          // result are not dropped.
          _assembler = FrameAssembler(maxFrameBytes: maxFrameBytes);
          _set(TransportConnectionState.connected);
          _connecting!.complete();
        } else {
          _fail(TransportException(TransportFailure.refused, ev.status));
        }
      case EndpointDisconnected():
        if (ev.endpointId != _endpoint) return;
        if (connecting) {
          _fail(const TransportException(
              TransportFailure.unreachable, 'disconnected while connecting'));
        } else if (_state == TransportConnectionState.connected) {
          unawaited(_closeLocal());
        }
      case PayloadReceived():
        if (ev.endpointId != _endpoint ||
            _state != TransportConnectionState.connected) {
          return;
        }
        try {
          final text = _assembler!.add(ev.bytes);
          if (text != null) _incoming.add(text);
        } on FrameError {
          unawaited(disconnect());
        }
      case EndpointLost():
        return;
    }
  }

  Future<void> _closeLocal() async {
    _endpoint = null;
    await _teardown();
    _set(TransportConnectionState.disconnected);
  }

  Future<void> _teardown() async {
    final c = _connecting;
    if (c != null && !c.isCompleted) {
      c.completeError(const TransportException(TransportFailure.closed));
      c.future.ignore();
    }
    _connecting = null;
    await _sub?.cancel();
    _sub = null;
    final ep = _endpoint;
    _endpoint = null;
    _requested = false;
    _targetName = null;
    _assembler = null;
    if (ep != null) {
      try {
        await _platform.disconnect(ep);
      } catch (_) {}
    }
    try {
      await _platform.stopDiscovery();
    } catch (_) {}
  }

  @override
  Future<void> disconnect() async {
    await _teardown();
    _set(TransportConnectionState.disconnected);
  }

  @override
  void send(String text) {
    final ep = _endpoint;
    if (_state != TransportConnectionState.connected || ep == null) {
      throw const TransportException(TransportFailure.notConnected);
    }
    final chunks = _encoder.encode(text);
    _sendChain = _sendChain.then((_) async {
      for (final c in chunks) {
        if (_endpoint != ep) return;
        await _platform.sendBytes(ep, c);
      }
    }).catchError((Object _) {
      if (_endpoint == ep) unawaited(disconnect());
    });
  }

  @override
  TransportConnectionState get state => _state;

  @override
  Stream<TransportConnectionState> get connectionState => _stateCtl.stream;

  @override
  Stream<String> get incomingMessages => _incoming.stream;

  @override
  String? get connectedHost => null;

  @override
  Future<void> dispose() async {
    await _teardown();
    await _incoming.close();
    await _stateCtl.close();
  }
}
