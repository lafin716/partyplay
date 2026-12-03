import 'dart:async';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';

/// Maps anything thrown while creating/joining/resuming a room to an
/// [ErrorCode] the UI can explain (see l10n `error*` strings).
///
/// platform_core currently wraps transport failures in
/// `RoomJoinException(ErrorCode.internal, 'TransportException(<failure>: ..)')`
/// so for [ErrorCode.internal] the message text is inspected as a fallback.
/// Once platform_core maps transport failures itself (T19) the fallback is a
/// no-op for those cases.
ErrorCode mapRoomError(Object error) {
  if (error is InviteParseException || error is FormatException) {
    return ErrorCode.invalidInvite;
  }
  if (error is TransportException) return mapTransportFailure(error.failure);
  if (error is TimeoutException) return ErrorCode.connectionTimeout;
  if (error is RoomJoinException) {
    if (error.code != ErrorCode.internal) return error.code;
    return _fromText(error.message) ?? ErrorCode.internal;
  }
  return _fromText(error.toString()) ?? ErrorCode.internal;
}

ErrorCode mapTransportFailure(TransportFailure f) => switch (f) {
      TransportFailure.timeout => ErrorCode.connectionTimeout,
      TransportFailure.unreachable ||
      TransportFailure.refused ||
      TransportFailure.notConnected ||
      TransportFailure.closed =>
        ErrorCode.hostUnreachable,
      TransportFailure.certificateMismatch => ErrorCode.certificateMismatch,
      TransportFailure.permissionDenied => ErrorCode.networkPermissionDenied,
      TransportFailure.bindFailed => ErrorCode.internal,
    };

ErrorCode? _fromText(String text) {
  final m = RegExp(r'TransportException\((\w+)').firstMatch(text);
  if (m != null) {
    for (final f in TransportFailure.values) {
      if (f.name == m.group(1)) return mapTransportFailure(f);
    }
  }
  if (text.contains('handshake timeout')) return ErrorCode.connectionTimeout;
  return null;
}
