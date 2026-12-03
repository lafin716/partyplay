import 'dart:async';

import 'transport.dart';

/// Runs several [HostTransport]s at once (e.g. Nearby + LAN WebSocket) and
/// presents them as one host.
///
/// Peer ids are namespaced as `<route>:<innerPeerId>` so ids from different
/// transports never collide. The combined connection count is capped at
/// [HostConfig.maxConnections]. Start succeeds when at least one inner
/// transport starts; failures of the others are kept in [startErrors]
/// (e.g. Nearby unavailable because Bluetooth permission was denied).
///
/// Routes listed in [localRoutes] (e.g. an in-process loopback for the host
/// device's own player) never contribute to the advertised endpoint, and
/// start fails unless at least one non-local route started — an invite that
/// nobody else can use is useless.
class CompositeHostTransport implements HostTransport {
  CompositeHostTransport(Map<String, HostTransport> routes,
      {Set<String> localRoutes = const {}})
      : _routes = Map.unmodifiable(routes),
        _local = Set.unmodifiable(localRoutes) {
    if (_routes.isEmpty) throw ArgumentError('at least one route required');
    if (!_local.every(_routes.containsKey) ||
        _routes.keys.every(_local.contains)) {
      throw ArgumentError('localRoutes must be a strict subset of routes');
    }
    for (final k in _routes.keys) {
      if (k.isEmpty || k.contains(':')) {
        throw ArgumentError.value(k, 'route', 'must be non-empty without ":"');
      }
    }
  }

  final Map<String, HostTransport> _routes;
  final Set<String> _local;
  final Set<String> _started = {};
  final Set<PeerId> _peers = {};
  final Map<String, Object> startErrors = {};
  final List<StreamSubscription<Object?>> _subs = [];
  final _events = StreamController<PeerConnectionEvent>.broadcast();
  final _incoming = StreamController<IncomingMessage>.broadcast();
  int _maxConnections = 12;

  /// Routes that are currently running.
  Set<String> get activeRoutes => Set.unmodifiable(_started);

  @override
  bool get isRunning => _started.isNotEmpty;

  @override
  Future<HostEndpoint> startHost(HostConfig config) async {
    if (isRunning) throw StateError('already running');
    _maxConnections = config.maxConnections;
    startErrors.clear();
    final endpoints = <String, HostEndpoint>{};
    for (final e in _routes.entries) {
      final route = e.key;
      final t = e.value;
      try {
        endpoints[route] = await t.startHost(config);
      } catch (err) {
        startErrors[route] = err;
        continue;
      }
      _started.add(route);
      _subs.add(t.connectionEvents.listen((ev) => _onEvent(route, ev)));
      _subs.add(t.incomingMessages.listen((m) {
        final id = _wrap(route, m.peerId);
        if (_peers.contains(id)) _incoming.add(IncomingMessage(id, m.text));
      }));
    }
    final public = [
      for (final e in endpoints.entries)
        if (!_local.contains(e.key)) e.value
    ];
    if (public.isEmpty) {
      await stopHost();
      final first = startErrors.values.firstOrNull;
      if (first is TransportException) throw first;
      throw TransportException(
          TransportFailure.bindFailed, first?.toString() ?? 'no route');
    }
    return _merge(public);
  }

  HostEndpoint _merge(Iterable<HostEndpoint> eps) {
    HostEndpoint? lan;
    String? nearby;
    for (final ep in eps) {
      if (lan == null && ep.addresses.isNotEmpty) lan = ep;
      nearby ??= ep.nearbyName;
    }
    final base =
        lan ?? const HostEndpoint(addresses: [], port: 0, secure: false);
    return base.copyWith(nearbyName: nearby);
  }

  void _onEvent(String route, PeerConnectionEvent ev) {
    final id = _wrap(route, ev.peerId);
    switch (ev) {
      case PeerConnected():
        if (_peers.length >= _maxConnections) {
          unawaited(_routes[route]!
              .disconnectPeer(ev.peerId, reason: PeerCloseReason.serverFull)
              .catchError((_) {}));
          return;
        }
        _peers.add(id);
        _events.add(PeerConnected(id, remoteAddress: ev.remoteAddress));
      case PeerDisconnected():
        if (_peers.remove(id)) _events.add(PeerDisconnected(id, ev.reason));
    }
  }

  static String _wrap(String route, PeerId inner) => '$route:$inner';

  (HostTransport, PeerId)? _unwrap(PeerId id) {
    final i = id.indexOf(':');
    if (i <= 0) return null;
    final t = _routes[id.substring(0, i)];
    return t == null ? null : (t, id.substring(i + 1));
  }

  @override
  void sendToPeer(PeerId peerId, String text) {
    if (!_peers.contains(peerId)) return;
    final u = _unwrap(peerId);
    u?.$1.sendToPeer(u.$2, text);
  }

  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {
    for (final id in _peers.toList()) {
      if (!except.contains(id)) sendToPeer(id, text);
    }
  }

  @override
  Future<void> disconnectPeer(PeerId peerId,
      {PeerCloseReason reason = PeerCloseReason.normal}) async {
    final u = _unwrap(peerId);
    if (u == null) return;
    await u.$1.disconnectPeer(u.$2, reason: reason);
  }

  @override
  Future<void> stopHost() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    final ids = _peers.toList();
    _peers.clear();
    for (final id in ids) {
      _events.add(PeerDisconnected(id, PeerCloseReason.hostStopped));
    }
    for (final r in _started.toList()) {
      try {
        await _routes[r]!.stopHost();
      } catch (_) {}
    }
    _started.clear();
  }

  @override
  Stream<PeerConnectionEvent> get connectionEvents => _events.stream;

  @override
  Stream<IncomingMessage> get incomingMessages => _incoming.stream;

  @override
  Future<void> dispose() async {
    await stopHost();
    for (final t in _routes.values) {
      await t.dispose();
    }
    await _events.close();
    await _incoming.close();
  }
}

/// One way a client can reach a host, used by [FallbackClientTransport].
class ClientRoute {
  const ClientRoute({
    required this.name,
    required this.transport,
    required this.canHandle,
    this.timeout,
  });

  final String name;
  final ClientTransport transport;

  /// Whether the target carries what this route needs (e.g. a nearby name).
  final bool Function(ConnectTarget target) canHandle;

  /// Overrides [ConnectTarget.timeout] for this route.
  final Duration? timeout;
}

/// Tries each applicable [ClientRoute] in order (e.g. Nearby, then LAN
/// WebSocket) and stays on the first one that connects. Every [connect] call
/// starts again from the first route, so a resume prefers Nearby too.
class FallbackClientTransport implements ClientTransport {
  FallbackClientTransport(List<ClientRoute> routes)
      : _routes = List.unmodifiable(routes) {
    if (_routes.isEmpty) throw ArgumentError('at least one route required');
    for (final r in _routes) {
      _subs.add(r.transport.incomingMessages.listen((m) {
        if (identical(r, _current)) _incoming.add(m);
      }));
      _subs.add(r.transport.connectionState.listen((s) {
        if (identical(r, _active)) _setState(s);
      }));
    }
  }

  final List<ClientRoute> _routes;
  final List<StreamSubscription<Object?>> _subs = [];
  final _incoming = StreamController<String>.broadcast();
  final _state = StreamController<TransportConnectionState>.broadcast();
  TransportConnectionState _s = TransportConnectionState.idle;

  /// Route whose messages are forwarded (set while attempting, too).
  ClientRoute? _current;

  /// Route that connected; its state changes are forwarded.
  ClientRoute? _active;

  /// Per-route failures of the last [connect] call (diagnostics).
  final Map<String, TransportException> lastErrors = {};

  /// Name of the route in use, or null.
  String? get activeRoute => _active?.name;

  void _setState(TransportConnectionState s) {
    if (_s == s) return;
    _s = s;
    if (!_state.isClosed) _state.add(s);
  }

  @override
  Future<void> connect(ConnectTarget target) async {
    lastErrors.clear();
    _active = null;
    _setState(TransportConnectionState.connecting);
    TransportException? last;
    for (final r in _routes) {
      if (!r.canHandle(target)) continue;
      _current = r;
      try {
        await r.transport.connect(
            r.timeout == null ? target : target.copyWith(timeout: r.timeout));
        _active = r;
        _setState(r.transport.state);
        return;
      } on TransportException catch (e) {
        lastErrors[r.name] = e;
        last = e;
      } catch (e) {
        last = TransportException(TransportFailure.unreachable, '$e');
        lastErrors[r.name] = last;
      }
      try {
        await r.transport.disconnect();
      } catch (_) {}
    }
    _current = null;
    _setState(TransportConnectionState.disconnected);
    throw last ??
        const TransportException(
            TransportFailure.unreachable, 'no route for target');
  }

  @override
  Future<void> disconnect() async {
    final a = _current;
    if (a != null) await a.transport.disconnect();
    _setState(TransportConnectionState.disconnected);
  }

  @override
  void send(String text) {
    final a = _active;
    if (a == null) {
      throw const TransportException(TransportFailure.notConnected);
    }
    a.transport.send(text);
  }

  @override
  TransportConnectionState get state => _s;

  @override
  Stream<TransportConnectionState> get connectionState => _state.stream;

  @override
  Stream<String> get incomingMessages => _incoming.stream;

  @override
  String? get connectedHost => _active?.transport.connectedHost;

  @override
  Future<void> dispose() async {
    for (final s in _subs) {
      await s.cancel();
    }
    for (final r in _routes) {
      await r.transport.dispose();
    }
    await _incoming.close();
    await _state.close();
  }
}
