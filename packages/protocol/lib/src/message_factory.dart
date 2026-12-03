import 'dart:math';

import 'envelope.dart';
import 'error_code.dart';
import 'message_type.dart';
import 'payloads/payloads.dart';

/// Generates unique ids for messages/commands. Injectable for tests.
abstract class IdGenerator {
  String next();
}

/// 96-bit random ids from a secure RNG, base36 encoded.
class RandomIdGenerator implements IdGenerator {
  RandomIdGenerator([Random? random]) : _r = random ?? Random.secure();
  final Random _r;

  @override
  String next() {
    final b = StringBuffer();
    for (var i = 0; i < 3; i++) {
      b.write(_r.nextInt(1 << 32).toRadixString(36).padLeft(7, '0'));
    }
    return b.toString();
  }
}

/// Deterministic ids for tests.
class SequentialIdGenerator implements IdGenerator {
  SequentialIdGenerator([this.prefix = 'id']);
  final String prefix;
  int _n = 0;
  @override
  String next() => '$prefix${++_n}';
}

/// Small helper to build envelopes with consistent ids/timestamps.
class MessageFactory {
  MessageFactory({IdGenerator? ids, int Function()? clock})
      : _ids = ids ?? RandomIdGenerator(),
        _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final IdGenerator _ids;
  final int Function() _clock;

  String newId() => _ids.next();
  int now() => _clock();

  Envelope build(
    MessageType type, {
    Map<String, dynamic>? payload,
    String? roomId,
    String? sessionId,
    String? playerId,
    String? commandId,
    int? sequence,
    int? stateVersion,
    String? turnId,
  }) =>
      Envelope(
        messageId: _ids.next(),
        messageType: type,
        roomId: roomId,
        sessionId: sessionId,
        playerId: playerId,
        commandId: commandId,
        sequence: sequence,
        stateVersion: stateVersion,
        turnId: turnId,
        timestamp: _clock(),
        payload: payload,
      );

  Envelope error(ErrorCode code,
          {String message = '',
          String? relatesTo,
          MessageType type = MessageType.error}) =>
      build(type,
          payload: ErrorPayload(
                  code: code.wire, message: message, relatesTo: relatesTo)
              .toJson());
}
