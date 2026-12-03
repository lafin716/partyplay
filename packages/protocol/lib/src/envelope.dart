import 'dart:convert';

import 'error_code.dart';
import 'message_type.dart';

/// Current protocol version. Bump on any breaking wire change.
const int kProtocolVersion = 1;

/// Hard limit for a single encoded message (UTF-8 bytes).
const int kMaxMessageBytes = 64 * 1024;

/// Common envelope for every message on the wire.
///
/// Field semantics (see docs/protocols/MESSAGE_SPEC.md):
/// * [playerId] on client→host messages is informational only and is NEVER
///   trusted; the host resolves identity from the authenticated connection.
/// * [sequence] is assigned by the host per recipient (monotonic).
/// * [stateVersion] is the host room state version after the change.
class Envelope {
  Envelope({
    this.protocolVersion = kProtocolVersion,
    required this.messageId,
    required this.messageType,
    this.roomId,
    this.sessionId,
    this.playerId,
    this.commandId,
    this.sequence,
    this.stateVersion,
    this.turnId,
    required this.timestamp,
    Map<String, dynamic>? payload,
  }) : payload = payload ?? const {};

  final int protocolVersion;
  final String messageId;
  final MessageType messageType;
  final String? roomId;
  final String? sessionId;
  final String? playerId;
  final String? commandId;
  final int? sequence;
  final int? stateVersion;
  final String? turnId;
  final int timestamp;
  final Map<String, dynamic> payload;

  MessageKind get kind => messageType.kind;

  Envelope copyWith({
    String? roomId,
    String? sessionId,
    String? playerId,
    int? sequence,
    int? stateVersion,
    String? turnId,
  }) =>
      Envelope(
        protocolVersion: protocolVersion,
        messageId: messageId,
        messageType: messageType,
        roomId: roomId ?? this.roomId,
        sessionId: sessionId ?? this.sessionId,
        playerId: playerId ?? this.playerId,
        commandId: commandId,
        sequence: sequence ?? this.sequence,
        stateVersion: stateVersion ?? this.stateVersion,
        turnId: turnId ?? this.turnId,
        timestamp: timestamp,
        payload: payload,
      );

  Map<String, dynamic> toJson() => {
        'protocolVersion': protocolVersion,
        'messageId': messageId,
        'messageType': messageType.wireName,
        if (roomId != null) 'roomId': roomId,
        if (sessionId != null) 'sessionId': sessionId,
        if (playerId != null) 'playerId': playerId,
        if (commandId != null) 'commandId': commandId,
        if (sequence != null) 'sequence': sequence,
        if (stateVersion != null) 'stateVersion': stateVersion,
        if (turnId != null) 'turnId': turnId,
        'timestamp': timestamp,
        'payload': payload,
      };

  String encode() => jsonEncode(toJson());

  @override
  String toString() =>
      'Envelope(${messageType.wireName} id=$messageId seq=$sequence v=$stateVersion)';
}

/// Result of decoding raw text into an [Envelope].
sealed class DecodeResult {
  const DecodeResult();
}

class DecodeOk extends DecodeResult {
  const DecodeOk(this.envelope);
  final Envelope envelope;
}

class DecodeFailure extends DecodeResult {
  const DecodeFailure(this.code, this.detail, {this.messageId});
  final ErrorCode code;
  final String detail;

  /// messageId if it could be extracted (for correlating the ERROR reply).
  final String? messageId;
}

/// Strict, defensive decoder. Never throws.
class EnvelopeCodec {
  const EnvelopeCodec({this.maxBytes = kMaxMessageBytes});

  final int maxBytes;

  DecodeResult decode(String raw) {
    // UTF-16 length is a cheap lower bound; check real UTF-8 size only when
    // close to the limit.
    if (raw.length > maxBytes ||
        (raw.length * 3 > maxBytes && utf8.encode(raw).length > maxBytes)) {
      return const DecodeFailure(ErrorCode.messageTooLarge, 'message too large');
    }
    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const DecodeFailure(ErrorCode.malformedMessage, 'invalid json');
    }
    if (json is! Map<String, dynamic>) {
      return const DecodeFailure(ErrorCode.malformedMessage, 'not an object');
    }
    final messageId = json['messageId'];
    final mid = messageId is String ? messageId : null;
    if (mid == null || mid.isEmpty || mid.length > 64) {
      return const DecodeFailure(ErrorCode.malformedMessage, 'bad messageId');
    }
    final version = json['protocolVersion'];
    if (version is! int) {
      return DecodeFailure(ErrorCode.malformedMessage, 'bad protocolVersion',
          messageId: mid);
    }
    if (version != kProtocolVersion) {
      return DecodeFailure(ErrorCode.protocolVersionMismatch,
          'expected $kProtocolVersion got $version',
          messageId: mid);
    }
    final typeName = json['messageType'];
    if (typeName is! String) {
      return DecodeFailure(ErrorCode.malformedMessage, 'bad messageType',
          messageId: mid);
    }
    final type = MessageType.fromWire(typeName);
    if (type == null) {
      return DecodeFailure(ErrorCode.unknownMessageType, typeName,
          messageId: mid);
    }
    final payload = json['payload'] ?? const <String, dynamic>{};
    if (payload is! Map<String, dynamic>) {
      return DecodeFailure(ErrorCode.malformedMessage, 'bad payload',
          messageId: mid);
    }
    final ts = json['timestamp'];
    try {
      return DecodeOk(Envelope(
        protocolVersion: version,
        messageId: mid,
        messageType: type,
        roomId: _optString(json, 'roomId'),
        sessionId: _optString(json, 'sessionId'),
        playerId: _optString(json, 'playerId'),
        commandId: _optString(json, 'commandId'),
        sequence: _optInt(json, 'sequence'),
        stateVersion: _optInt(json, 'stateVersion'),
        turnId: _optString(json, 'turnId'),
        timestamp: ts is int ? ts : 0,
        payload: payload,
      ));
    } on FormatException catch (e) {
      return DecodeFailure(ErrorCode.malformedMessage, e.message,
          messageId: mid);
    }
  }

  static String? _optString(Map<String, dynamic> j, String k) {
    final v = j[k];
    if (v == null) return null;
    if (v is! String || v.length > 128) throw FormatException('bad $k');
    return v;
  }

  static int? _optInt(Map<String, dynamic> j, String k) {
    final v = j[k];
    if (v == null) return null;
    if (v is! int) throw FormatException('bad $k');
    return v;
  }
}
