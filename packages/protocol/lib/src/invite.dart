import 'envelope.dart';

/// Room invite encoded in the QR code.
///
/// Format:
/// `partyplay://join?v=1&r=<roomId>&h=<ip1,ip2>&p=<port>&t=<joinToken>&m=<max>&s=<ws|wss>&f=<sha256hex>&n=<nearbyName>`
///
/// `n` (optional) is the host's Nearby Connections rendezvous name. Clients try
/// Nearby first and fall back to the LAN WebSocket (`h`/`p`). When `n` is
/// present, `h`/`p` may be omitted (Nearby-only room). Older parsers ignore `n`.
///
/// The same data can also be typed manually (invite code fallback).
class RoomInvite {
  const RoomInvite({
    required this.protocolVersion,
    required this.roomId,
    required this.hosts,
    required this.port,
    required this.joinToken,
    required this.maxPlayers,
    required this.secure,
    this.certFingerprint,
    this.nearbyName,
  });

  static const scheme = 'partyplay';

  final int protocolVersion;
  final String roomId;

  /// Candidate host IPv4 addresses, best first.
  final List<String> hosts;
  final int port;
  final String joinToken;
  final int maxPlayers;

  /// true → wss with pinned certificate [certFingerprint] (SHA-256 hex of DER).
  final bool secure;
  final String? certFingerprint;

  /// Nearby Connections rendezvous name, or null when the host has no Nearby.
  final String? nearbyName;

  /// True when the LAN WebSocket route is usable.
  bool get hasLan => hosts.isNotEmpty && port > 0;

  RoomInvite copyWith({List<String>? hosts, String? nearbyName}) => RoomInvite(
        protocolVersion: protocolVersion,
        roomId: roomId,
        hosts: hosts ?? this.hosts,
        port: port,
        joinToken: joinToken,
        maxPlayers: maxPlayers,
        secure: secure,
        certFingerprint: certFingerprint,
        nearbyName: nearbyName ?? this.nearbyName,
      );

  Uri toUri() => Uri(
        scheme: scheme,
        host: 'join',
        queryParameters: {
          'v': '$protocolVersion',
          'r': roomId,
          if (hosts.isNotEmpty) 'h': hosts.join(','),
          if (hosts.isNotEmpty) 'p': '$port',
          't': joinToken,
          'm': '$maxPlayers',
          's': secure ? 'wss' : 'ws',
          if (certFingerprint != null) 'f': certFingerprint!,
          if (nearbyName != null) 'n': nearbyName!,
        },
      );

  @override
  String toString() => toUri().toString();

  /// Parses a QR/invite string. Throws [InviteParseException] when invalid.
  /// Version mismatch is NOT an error here; check [isCompatible].
  static RoomInvite parse(String raw) {
    final Uri uri;
    try {
      uri = Uri.parse(raw.trim());
    } on FormatException {
      throw const InviteParseException('not a uri');
    }
    if (uri.scheme != scheme || uri.host != 'join') {
      throw const InviteParseException('not a PartyPlay invite');
    }
    final q = uri.queryParameters;
    String req(String k) {
      final v = q[k];
      if (v == null || v.isEmpty) throw InviteParseException('missing $k');
      return v;
    }

    final n = q['n'];
    if (n != null && !nearbyNamePattern.hasMatch(n)) {
      throw const InviteParseException('bad nearby name');
    }
    final v = int.tryParse(req('v'));
    if (v == null) throw const InviteParseException('bad version/port');
    final max = int.tryParse(q['m'] ?? '8');
    final hostsRaw = q['h'] ?? '';
    final hosts = hostsRaw
        .split(',')
        .map((e) => e.trim())
        .where((e) => _ipv4.hasMatch(e))
        .toList();
    var port = 0;
    if (hosts.isNotEmpty || n == null) {
      final p = int.tryParse(q['p'] ?? '');
      if (p == null || p <= 0 || p > 65535) {
        throw InviteParseException(
            q['p'] == null ? 'missing p' : 'bad version/port');
      }
      port = p;
      if (hosts.isEmpty) {
        throw InviteParseException(
            hostsRaw.isEmpty ? 'missing h' : 'no valid host');
      }
    }
    final s = q['s'] ?? 'ws';
    if (s != 'ws' && s != 'wss') throw const InviteParseException('bad scheme');
    final secure = s == 'wss';
    final f = q['f'];
    if (secure && (f == null || !_hex64.hasMatch(f))) {
      throw const InviteParseException('missing certificate fingerprint');
    }
    return RoomInvite(
      protocolVersion: v,
      roomId: req('r'),
      hosts: hosts,
      port: port,
      joinToken: req('t'),
      maxPlayers: max ?? 8,
      secure: secure,
      certFingerprint: f?.toLowerCase(),
      nearbyName: n,
    );
  }

  bool get isCompatible => protocolVersion == kProtocolVersion;

  static final _ipv4 = RegExp(
      r'^((25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)\.){3}(25[0-5]|2[0-4]\d|1\d\d|[1-9]?\d)$');
  /// Allowed Nearby rendezvous names (also the advertised endpoint info).
  static final nearbyNamePattern = RegExp(r'^[A-Za-z0-9]{6,32}$');
  static final _hex64 = RegExp(r'^[0-9a-fA-F]{64}$');
}

class InviteParseException implements Exception {
  const InviteParseException(this.reason);
  final String reason;
  @override
  String toString() => 'InviteParseException: $reason';
}
