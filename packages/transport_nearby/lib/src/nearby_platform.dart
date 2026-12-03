import 'dart:typed_data';

/// The OS side of Nearby Connections, as seen from Dart.
///
/// The app implements this over the `app.partyplay/nearby` method/event
/// channels (docs/architecture/NEARBY_CHANNEL.md). Tests use
/// `FakeNearbyNetwork` from `package:transport_nearby/testing.dart`.
///
/// Failures are reported as [NearbyPlatformException].
abstract class NearbyPlatform {
  /// Requests the runtime permissions Nearby needs. True when all granted.
  Future<bool> ensurePermissions();

  /// Whether Nearby can run at all (e.g. Google Play services present).
  Future<bool> isAvailable();

  Future<void> startAdvertising(String endpointInfo);
  Future<void> stopAdvertising();
  Future<void> startDiscovery();
  Future<void> stopDiscovery();
  Future<void> requestConnection(String endpointId, String endpointInfo);
  Future<void> acceptConnection(String endpointId);
  Future<void> rejectConnection(String endpointId);

  /// Sends one BYTES payload (at most [kNearbyMaxPayloadBytes]).
  Future<void> sendBytes(String endpointId, Uint8List bytes);
  Future<void> disconnect(String endpointId);

  /// Stops advertising, discovery and every connection.
  Future<void> stopAll();

  Stream<NearbyEvent> get events;
}

/// Upper bound for one native BYTES payload that PartyPlay sends. Nearby
/// allows more, but small payloads keep latency and memory predictable.
const int kNearbyMaxPayloadBytes = 30 * 1024;

/// Error codes shared with the native bridges.
abstract final class NearbyErrorCode {
  static const unavailable = 'UNAVAILABLE';
  static const permissionDenied = 'PERMISSION_DENIED';
  static const alreadyAdvertising = 'ALREADY_ADVERTISING';
  static const alreadyDiscovering = 'ALREADY_DISCOVERING';
  static const notConnected = 'NOT_CONNECTED';
  static const failed = 'FAILED';
}

class NearbyPlatformException implements Exception {
  const NearbyPlatformException(this.code, [this.message = '']);
  final String code;
  final String message;
  @override
  String toString() => 'NearbyPlatformException($code: $message)';
}

/// Events from the OS. `endpointId` is the platform's opaque id.
sealed class NearbyEvent {
  const NearbyEvent(this.endpointId);
  final String endpointId;

  /// Parses the event-channel map. Returns null for unknown/invalid events.
  static NearbyEvent? fromMap(Object? raw) {
    if (raw is! Map) return null;
    final type = raw['type'];
    final id = raw['endpointId'];
    if (type is! String || id is! String || id.isEmpty) return null;
    String str(String k) => raw[k] is String ? raw[k] as String : '';
    switch (type) {
      case 'endpointFound':
        return EndpointFound(id, str('endpointInfo'));
      case 'endpointLost':
        return EndpointLost(id);
      case 'connectionInitiated':
        return ConnectionInitiated(id,
            endpointInfo: str('endpointInfo'),
            authToken: str('authToken'),
            incoming: raw['incoming'] == true);
      case 'connectionResult':
        return ConnectionResult(id,
            success: raw['success'] == true, status: str('status'));
      case 'disconnected':
        return EndpointDisconnected(id);
      case 'payload':
        final b = raw['bytes'];
        if (b is Uint8List) return PayloadReceived(id, b);
        if (b is List<int>) return PayloadReceived(id, Uint8List.fromList(b));
        return null;
    }
    return null;
  }
}

class EndpointFound extends NearbyEvent {
  const EndpointFound(super.endpointId, this.endpointInfo);
  final String endpointInfo;
}

class EndpointLost extends NearbyEvent {
  const EndpointLost(super.endpointId);
}

class ConnectionInitiated extends NearbyEvent {
  const ConnectionInitiated(super.endpointId,
      {required this.endpointInfo,
      required this.authToken,
      required this.incoming});
  final String endpointInfo;

  /// Short code both sides see. Secret-ish: never log it (see [toString]).
  final String authToken;
  final bool incoming;

  @override
  String toString() =>
      'ConnectionInitiated($endpointId, incoming: $incoming, authToken: ***)';
}

class ConnectionResult extends NearbyEvent {
  const ConnectionResult(super.endpointId,
      {required this.success, this.status = ''});
  final bool success;
  final String status;
}

class EndpointDisconnected extends NearbyEvent {
  const EndpointDisconnected(super.endpointId);
}

class PayloadReceived extends NearbyEvent {
  const PayloadReceived(super.endpointId, this.bytes);
  final Uint8List bytes;

  @override
  String toString() => 'PayloadReceived($endpointId, ${bytes.length} bytes)';
}
