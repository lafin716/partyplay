import 'dart:async';

import 'transport.dart';

/// In-process transport pair for deterministic tests of the room layer.
///
/// Delivery is asynchronous (microtask) and ordered per connection, mirroring
/// WebSocket semantics. [MemoryNetwork.dropLink] simulates abrupt network loss
/// (no close frame reaches the other side until the host notices).
class MemoryNetwork {
  final Map<String, MemoryHostTransport> _hosts = {};
  int _peerSeq = 0;

  MemoryHostTransport createHost(String address) =>
      MemoryHostTransport._(this, address);

  MemoryClientTransport createClient() => MemoryClientTransport._(this);

  String _nextPeerId() => 'peer${++_peerSeq}';
}

class _Link {
  _Link(this.peerId, this.host, this.client);
  final PeerId peerId;
  final MemoryHostTransport host;
  final MemoryClientTransport client;
  bool alive = true;
}

class MemoryHostTransport implements HostTransport {
  MemoryHostTransport._(this._net, this.address);

  final MemoryNetwork _net;
  final String address;
  final Map<PeerId, _Link> _links = {};
  final _events = StreamController<PeerConnectionEvent>.broadcast();
  final _incoming = StreamController<IncomingMessage>.broadcast();
  HostConfig _config = const HostConfig();
  bool _running = false;
  static int _portSeq = 40000;
  int _port = 0;

  /// Port assigned by the last [startHost] (0 before that).
  int get port => _port;

  @override
  bool get isRunning => _running;

  @override
  Future<HostEndpoint> startHost(HostConfig config) async {
    _config = config;
    _running = true;
    _port = config.port == 0 ? ++_portSeq : config.port;
    _net._hosts['$address:$_port'] = this;
    return HostEndpoint(addresses: [address], port: _port, secure: false);
  }

  _Link? _accept(MemoryClientTransport client) {
    if (!_running || _links.length >= _config.maxConnections) return null;
    final link = _Link(_net._nextPeerId(), this, client);
    _links[link.peerId] = link;
    scheduleMicrotask(() => _events.add(PeerConnected(link.peerId)));
    return link;
  }

  void _fromClient(_Link link, String text) {
    if (!link.alive) return;
    if (text.length > _config.maxFrameBytes) {
      _close(link, PeerCloseReason.tooLarge);
      return;
    }
    _incoming.add(IncomingMessage(link.peerId, text));
  }

  void _close(_Link link, PeerCloseReason reason, {bool notifyClient = true}) {
    if (!link.alive) return;
    link.alive = false;
    _links.remove(link.peerId);
    _events.add(PeerDisconnected(link.peerId, reason));
    if (notifyClient) link.client._remoteClosed();
  }

  @override
  void sendToPeer(PeerId peer, String text) {
    final link = _links[peer];
    if (link == null || !link.alive) return;
    scheduleMicrotask(() => link.client._deliver(link, text));
  }

  @override
  void broadcast(String text, {Set<PeerId> except = const {}}) {
    for (final p in _links.keys.toList()) {
      if (!except.contains(p)) sendToPeer(p, text);
    }
  }

  @override
  Future<void> disconnectPeer(PeerId peer,
      {PeerCloseReason reason = PeerCloseReason.normal}) async {
    final link = _links[peer];
    if (link != null) _close(link, reason);
  }

  @override
  Stream<PeerConnectionEvent> get connectionEvents => _events.stream;

  @override
  Stream<IncomingMessage> get incomingMessages => _incoming.stream;

  @override
  Future<void> stopHost() async {
    for (final l in _links.values.toList()) {
      _close(l, PeerCloseReason.hostStopped);
    }
    _net._hosts.remove('$address:$_port');
    _running = false;
  }

  @override
  Future<void> dispose() async {
    await stopHost();
    await _events.close();
    await _incoming.close();
  }

  /// Test hook: silently kill a link (like Wi-Fi loss). The host only learns
  /// about it via its heartbeat timeout unless [hostNotices] is true.
  void dropLink(PeerId peer, {bool hostNotices = false}) {
    final link = _links[peer];
    if (link == null) return;
    if (hostNotices) {
      _close(link, PeerCloseReason.timeout, notifyClient: false);
    } else {
      link.alive = false; // frames silently dropped both ways
    }
    link.client._remoteClosed();
  }

  List<PeerId> get peers => _links.keys.toList();
}

class MemoryClientTransport implements ClientTransport {
  MemoryClientTransport._(this._net);

  final MemoryNetwork _net;
  _Link? _link;
  final _state = StreamController<TransportConnectionState>.broadcast();
  final _incoming = StreamController<String>.broadcast();
  TransportConnectionState _current = TransportConnectionState.idle;
  String? _connectedHost;

  void _set(TransportConnectionState s) {
    _current = s;
    _state.add(s);
  }

  @override
  Future<void> connect(ConnectTarget target) async {
    _set(TransportConnectionState.connecting);
    await Future<void>.delayed(Duration.zero);
    for (final h in target.hosts) {
      final host = _net._hosts['$h:${target.port}'];
      if (host == null) continue;
      final link = host._accept(this);
      if (link == null) {
        _set(TransportConnectionState.disconnected);
        throw const TransportException(TransportFailure.refused, 'full');
      }
      _link = link;
      _connectedHost = h;
      _set(TransportConnectionState.connected);
      return;
    }
    _set(TransportConnectionState.disconnected);
    throw const TransportException(TransportFailure.unreachable);
  }

  void _deliver(_Link link, String text) {
    if (identical(link, _link) && link.alive) _incoming.add(text);
  }

  void _remoteClosed() {
    _link = null;
    if (_current != TransportConnectionState.disconnected) {
      _set(TransportConnectionState.disconnected);
    }
  }

  @override
  void send(String text) {
    final link = _link;
    if (link == null) {
      throw const TransportException(TransportFailure.notConnected);
    }
    scheduleMicrotask(() => link.host._fromClient(link, text));
  }

  @override
  Future<void> disconnect() async {
    final link = _link;
    _link = null;
    if (link != null) {
      link.host._close(link, PeerCloseReason.remoteClosed, notifyClient: false);
    }
    if (_current != TransportConnectionState.disconnected) {
      _set(TransportConnectionState.disconnected);
    }
  }

  @override
  TransportConnectionState get state => _current;

  @override
  Stream<TransportConnectionState> get connectionState => _state.stream;

  @override
  Stream<String> get incomingMessages => _incoming.stream;

  @override
  String? get connectedHost => _connectedHost;

  @override
  Future<void> dispose() async {
    await disconnect();
    await _state.close();
    await _incoming.close();
  }
}
