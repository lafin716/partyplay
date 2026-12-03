import 'dart:async';
import 'dart:typed_data';

import 'nearby_platform.dart';

/// Simulates the radio medium shared by several [FakeNearbyPlatform]s.
///
/// Mirrors the native bridges' observable behaviour: discovery reports
/// advertisers, a connection needs both sides to accept, BYTES payloads are
/// size-limited, and a local [NearbyPlatform.disconnect] only notifies the
/// remote side (as on Android). Events are delivered asynchronously.
class FakeNearbyNetwork {
  final List<FakeNearbyPlatform> _devices = [];
  final Map<String, _Link> _links = {};
  int _seq = 0;

  /// Hard limit for one payload, like the native side would enforce.
  int maxPayloadBytes = 32 * 1024;

  FakeNearbyPlatform createPlatform(
      {bool available = true, bool permitted = true}) {
    final d = FakeNearbyPlatform._(this, 'EP${++_seq}')
      ..available = available
      ..permitted = permitted;
    _devices.add(d);
    return d;
  }

  FakeNearbyPlatform? _byId(String id) {
    for (final d in _devices) {
      if (d.endpointId == id) return d;
    }
    return null;
  }

  static String _key(String a, String b) =>
      a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';

  /// Abrupt link loss: both sides get `disconnected`.
  void dropLink(FakeNearbyPlatform a, FakeNearbyPlatform b) {
    final l = _links.remove(_key(a.endpointId, b.endpointId));
    if (l == null) return;
    a._emit(EndpointDisconnected(b.endpointId));
    b._emit(EndpointDisconnected(a.endpointId));
  }
}

class _Link {
  _Link(this.a, this.b);
  final FakeNearbyPlatform a;
  final FakeNearbyPlatform b;
  final Set<String> accepted = {};
  bool connected = false;
  FakeNearbyPlatform other(FakeNearbyPlatform me) => identical(me, a) ? b : a;
}

class FakeNearbyPlatform implements NearbyPlatform {
  FakeNearbyPlatform._(this._net, this.endpointId);

  final FakeNearbyNetwork _net;

  /// How other devices see this one.
  final String endpointId;
  bool available = true;
  bool permitted = true;
  String? advertisingInfo;
  bool discovering = false;
  int sentPayloads = 0;
  final _events = StreamController<NearbyEvent>.broadcast();

  void _emit(NearbyEvent e) => scheduleMicrotask(() {
        if (!_events.isClosed) _events.add(e);
      });

  void _check() {
    if (!available) {
      throw const NearbyPlatformException(NearbyErrorCode.unavailable);
    }
    if (!permitted) {
      throw const NearbyPlatformException(NearbyErrorCode.permissionDenied);
    }
  }

  @override
  Stream<NearbyEvent> get events => _events.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> ensurePermissions() async => permitted;

  @override
  Future<void> startAdvertising(String endpointInfo) async {
    _check();
    if (advertisingInfo != null) {
      throw const NearbyPlatformException(NearbyErrorCode.alreadyAdvertising);
    }
    advertisingInfo = endpointInfo;
    for (final d in _net._devices) {
      if (!identical(d, this) && d.discovering) {
        d._emit(EndpointFound(endpointId, endpointInfo));
      }
    }
  }

  @override
  Future<void> stopAdvertising() async => advertisingInfo = null;

  @override
  Future<void> startDiscovery() async {
    _check();
    if (discovering) {
      throw const NearbyPlatformException(NearbyErrorCode.alreadyDiscovering);
    }
    discovering = true;
    for (final d in _net._devices) {
      final info = d.advertisingInfo;
      if (!identical(d, this) && info != null) {
        _emit(EndpointFound(d.endpointId, info));
      }
    }
  }

  @override
  Future<void> stopDiscovery() async => discovering = false;

  @override
  Future<void> requestConnection(String endpointId, String endpointInfo) async {
    _check();
    final target = _net._byId(endpointId);
    final info = target?.advertisingInfo;
    if (target == null || info == null) {
      throw const NearbyPlatformException(
          NearbyErrorCode.failed, 'no endpoint');
    }
    final key = FakeNearbyNetwork._key(this.endpointId, endpointId);
    if (_net._links.containsKey(key)) {
      throw const NearbyPlatformException(NearbyErrorCode.failed, 'busy');
    }
    _net._links[key] = _Link(this, target);
    _emit(ConnectionInitiated(endpointId,
        endpointInfo: info, authToken: '1234', incoming: false));
    target._emit(ConnectionInitiated(this.endpointId,
        endpointInfo: endpointInfo, authToken: '1234', incoming: true));
  }

  _Link? _link(String other) =>
      _net._links[FakeNearbyNetwork._key(endpointId, other)];

  @override
  Future<void> acceptConnection(String endpointId) async {
    final l = _link(endpointId);
    if (l == null || l.connected) {
      throw const NearbyPlatformException(NearbyErrorCode.failed);
    }
    l.accepted.add(this.endpointId);
    if (l.accepted.length == 2) {
      l.connected = true;
      l.a._emit(ConnectionResult(l.b.endpointId, success: true));
      l.b._emit(ConnectionResult(l.a.endpointId, success: true));
    }
  }

  @override
  Future<void> rejectConnection(String endpointId) async {
    final key = FakeNearbyNetwork._key(this.endpointId, endpointId);
    final l = _net._links.remove(key);
    if (l == null) return;
    l.a._emit(
        ConnectionResult(l.b.endpointId, success: false, status: 'REJECTED'));
    l.b._emit(
        ConnectionResult(l.a.endpointId, success: false, status: 'REJECTED'));
  }

  @override
  Future<void> sendBytes(String endpointId, Uint8List bytes) async {
    final l = _link(endpointId);
    if (l == null || !l.connected) {
      throw const NearbyPlatformException(NearbyErrorCode.notConnected);
    }
    if (bytes.length > _net.maxPayloadBytes) {
      throw const NearbyPlatformException(NearbyErrorCode.failed, 'too big');
    }
    sentPayloads++;
    l
        .other(this)
        ._emit(PayloadReceived(this.endpointId, Uint8List.fromList(bytes)));
  }

  @override
  Future<void> disconnect(String endpointId) async {
    final l =
        _net._links.remove(FakeNearbyNetwork._key(this.endpointId, endpointId));
    if (l == null) return;
    l.other(this)._emit(EndpointDisconnected(this.endpointId));
  }

  @override
  Future<void> stopAll() async {
    advertisingInfo = null;
    discovering = false;
    for (final e in _net._links.entries.toList()) {
      final l = e.value;
      if (identical(l.a, this) || identical(l.b, this)) {
        await disconnect(l.other(this).endpointId);
      }
    }
  }

  Future<void> close() => _events.close();
}
