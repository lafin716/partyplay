import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:protocol/protocol.dart';

import 'room/room_controller.dart';

/// User-facing text for every [ErrorCode]. Exhaustive: adding a code without
/// a string is a compile error.
String errorText(AppLocalizations l, ErrorCode c) => switch (c) {
      ErrorCode.malformedMessage => l.errorMalformedMessage,
      ErrorCode.messageTooLarge => l.errorMessageTooLarge,
      ErrorCode.unknownMessageType => l.errorUnknownMessageType,
      ErrorCode.protocolVersionMismatch => l.errorProtocolVersionMismatch,
      ErrorCode.rateLimited => l.errorRateLimited,
      ErrorCode.notAuthenticated => l.errorNotAuthenticated,
      ErrorCode.notAllowed => l.errorNotAllowed,
      ErrorCode.invalidJoinToken => l.errorInvalidJoinToken,
      ErrorCode.joinTokenExpired => l.errorJoinTokenExpired,
      ErrorCode.roomFull => l.errorRoomFull,
      ErrorCode.roomNotJoinable => l.errorRoomNotJoinable,
      ErrorCode.roomClosed => l.errorRoomClosed,
      ErrorCode.invalidProfile => l.errorInvalidProfile,
      ErrorCode.invalidReconnectToken => l.errorInvalidReconnectToken,
      ErrorCode.unknownPlayer => l.errorUnknownPlayer,
      ErrorCode.sessionMismatch => l.errorSessionMismatch,
      ErrorCode.reconnectWindowExpired => l.errorReconnectWindowExpired,
      ErrorCode.invalidState => l.errorInvalidState,
      ErrorCode.alreadySeated => l.errorAlreadySeated,
      ErrorCode.seatingNotActive => l.errorSeatingNotActive,
      ErrorCode.invalidSeatOrder => l.errorInvalidSeatOrder,
      ErrorCode.unknownGame => l.errorUnknownGame,
      ErrorCode.playerCountUnsupported => l.errorPlayerCountUnsupported,
      ErrorCode.playersNotReady => l.errorPlayersNotReady,
      ErrorCode.gamePaused => l.errorGamePaused,
      ErrorCode.notYourTurn => l.errorNotYourTurn,
      ErrorCode.staleTurn => l.errorStaleTurn,
      ErrorCode.invalidCommand => l.errorInvalidCommand,
      ErrorCode.inputLocked => l.errorInputLocked,
      ErrorCode.duplicateCommand => l.errorDuplicateCommand,
      ErrorCode.connectionTimeout => l.errorConnectionTimeout,
      ErrorCode.hostUnreachable => l.errorHostUnreachable,
      ErrorCode.networkPermissionDenied => l.errorNetworkPermissionDenied,
      ErrorCode.certificateMismatch => l.errorCertificateMismatch,
      ErrorCode.invalidInvite => l.errorInvalidInvite,
      ErrorCode.internal => l.errorInternal,
    };

/// Same as [errorText] but for a raw wire code (e.g. `RoomClientState.lastError`).
String errorTextFromWire(AppLocalizations l, String? wire) {
  for (final c in ErrorCode.values) {
    if (c.wire == wire) return errorText(l, c);
  }
  return l.errorInternal;
}

/// Localized name of a game from its GameDefinition i18n key.
String gameName(AppLocalizations l, String gameId, {String? fallback}) =>
    switch (gameId) {
      'joker' => l.gameJokerName,
      'countdown' => l.gameCountdownName,
      _ => fallback ?? gameId,
    };

String gameDescription(AppLocalizations l, String gameId, {String? fallback}) =>
    switch (gameId) {
      'joker' => l.gameJokerDescription,
      'countdown' => l.gameCountdownDescription,
      _ => fallback ?? '',
    };

String gameRules(AppLocalizations l, String gameId) => switch (gameId) {
      'joker' => l.gameJokerRules,
      'countdown' => l.gameCountdownRules,
      _ => '',
    };

String endReasonText(AppLocalizations l, RoomEndReason? r) => switch (r) {
      RoomEndReason.left || null => l.endReasonLeft,
      RoomEndReason.closedByHost => l.endReasonClosedByHost,
      RoomEndReason.kicked => l.endReasonKicked,
      RoomEndReason.hostLost => l.endReasonHostLost,
      RoomEndReason.expired => l.endReasonExpired,
    };
