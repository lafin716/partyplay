/// Stable error codes sent in ERROR / *_REJECTED payloads.
/// UI maps these to localized, user friendly messages.
enum ErrorCode {
  // envelope / transport level
  malformedMessage('MALFORMED_MESSAGE'),
  messageTooLarge('MESSAGE_TOO_LARGE'),
  unknownMessageType('UNKNOWN_MESSAGE_TYPE'),
  protocolVersionMismatch('PROTOCOL_VERSION_MISMATCH'),
  rateLimited('RATE_LIMITED'),
  notAuthenticated('NOT_AUTHENTICATED'),
  notAllowed('NOT_ALLOWED'),

  // join
  invalidJoinToken('INVALID_JOIN_TOKEN'),
  joinTokenExpired('JOIN_TOKEN_EXPIRED'),
  roomFull('ROOM_FULL'),
  roomNotJoinable('ROOM_NOT_JOINABLE'),
  roomClosed('ROOM_CLOSED'),
  invalidProfile('INVALID_PROFILE'),

  // reconnect
  invalidReconnectToken('INVALID_RECONNECT_TOKEN'),
  unknownPlayer('UNKNOWN_PLAYER'),
  sessionMismatch('SESSION_MISMATCH'),
  reconnectWindowExpired('RECONNECT_WINDOW_EXPIRED'),

  // lobby / seating / game
  invalidState('INVALID_STATE'),
  alreadySeated('ALREADY_SEATED'),
  seatingNotActive('SEATING_NOT_ACTIVE'),
  invalidSeatOrder('INVALID_SEAT_ORDER'),
  unknownGame('UNKNOWN_GAME'),
  playerCountUnsupported('PLAYER_COUNT_UNSUPPORTED'),
  playersNotReady('PLAYERS_NOT_READY'),
  gamePaused('GAME_PAUSED'),
  notYourTurn('NOT_YOUR_TURN'),
  staleTurn('STALE_TURN'),
  invalidCommand('INVALID_COMMAND'),
  inputLocked('INPUT_LOCKED'),
  duplicateCommand('DUPLICATE_COMMAND'),

  // client side only (never sent on the wire)
  connectionTimeout('CONNECTION_TIMEOUT'),
  hostUnreachable('HOST_UNREACHABLE'),
  networkPermissionDenied('NETWORK_PERMISSION_DENIED'),
  certificateMismatch('CERTIFICATE_MISMATCH'),
  invalidInvite('INVALID_INVITE'),
  internal('INTERNAL');

  const ErrorCode(this.wire);
  final String wire;

  static final Map<String, ErrorCode> _byWire = {
    for (final c in ErrorCode.values) c.wire: c,
  };

  static ErrorCode fromWire(String? wire) =>
      _byWire[wire] ?? ErrorCode.internal;
}
