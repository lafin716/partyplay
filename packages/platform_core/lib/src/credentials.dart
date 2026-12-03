import 'package:protocol/protocol.dart' show ErrorCode;

/// Everything a client needs to resume a seat after the app restarts.
/// Contains a reconnect token: persist it only in secure local storage and
/// never log it unmasked (use LogMask.token).
class RoomCredentials {
  const RoomCredentials({
    required this.roomId,
    required this.playerId,
    required this.reconnectToken,
    required this.clientInstanceId,
    required this.hosts,
    required this.port,
    required this.secure,
    this.certFingerprint,
    this.nearbyName,
  });

  final String roomId;
  final String playerId;
  final String reconnectToken;
  final String clientInstanceId;
  final List<String> hosts;
  final int port;
  final bool secure;
  final String? certFingerprint;

  /// Nearby Connections advertising name of the host (null for LAN-only rooms).
  final String? nearbyName;

  RoomCredentials copyWith({String? reconnectToken, List<String>? hosts}) =>
      RoomCredentials(
        roomId: roomId,
        playerId: playerId,
        reconnectToken: reconnectToken ?? this.reconnectToken,
        clientInstanceId: clientInstanceId,
        hosts: hosts ?? this.hosts,
        port: port,
        secure: secure,
        certFingerprint: certFingerprint,
        nearbyName: nearbyName,
      );

  Map<String, dynamic> toJson() => {
        'roomId': roomId,
        'playerId': playerId,
        'reconnectToken': reconnectToken,
        'clientInstanceId': clientInstanceId,
        'hosts': hosts,
        'port': port,
        'secure': secure,
        if (certFingerprint != null) 'certFingerprint': certFingerprint,
        if (nearbyName != null) 'nearbyName': nearbyName,
      };

  /// Throws [FormatException] on any missing or mistyped field.
  factory RoomCredentials.fromJson(Map<String, dynamic> json) {
    String str(String k) {
      final v = json[k];
      if (v is! String || v.isEmpty) throw FormatException('bad $k');
      return v;
    }

    final hosts = json['hosts'];
    final port = json['port'];
    final secure = json['secure'];
    final fp = json['certFingerprint'];
    final nb = json['nearbyName'];
    if (hosts is! List || hosts.any((h) => h is! String)) {
      throw const FormatException('bad hosts');
    }
    if (port is! int) throw const FormatException('bad port');
    if (secure is! bool) throw const FormatException('bad secure');
    if (fp != null && fp is! String) throw const FormatException('bad fingerprint');
    if (nb != null && (nb is! String || nb.isEmpty)) {
      throw const FormatException('bad nearbyName');
    }
    if ((hosts.isEmpty) && nb == null) throw const FormatException('no route');
    return RoomCredentials(
      roomId: str('roomId'),
      playerId: str('playerId'),
      reconnectToken: str('reconnectToken'),
      clientInstanceId: str('clientInstanceId'),
      hosts: List<String>.unmodifiable(hosts.cast<String>()),
      port: port,
      secure: secure,
      certFingerprint: fp as String?,
      nearbyName: nb as String?,
    );
  }

  @override
  String toString() => 'RoomCredentials(room=$roomId player=$playerId token=***)';
}

/// Thrown by RoomClient.join / resume when the host refuses.
class RoomJoinException implements Exception {
  const RoomJoinException(this.code, [this.message = '']);
  final ErrorCode code;
  final String message;
  @override
  String toString() => 'RoomJoinException(${code.wire}: $message)';
}
