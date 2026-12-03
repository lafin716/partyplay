/// Message categories of the PartyPlay application protocol.
enum MessageKind { command, event, snapshot, response, error }

/// All wire message types. The wire name is the SCREAMING_SNAKE_CASE string.
///
/// Game specific commands/events travel inside [gameCommand] / [gameEvent]
/// payloads and are owned by each game module.
enum MessageType {
  // --- connection / join ---
  joinRequest('JOIN_REQUEST', MessageKind.command),
  joinAccepted('JOIN_ACCEPTED', MessageKind.response),
  joinRejected('JOIN_REJECTED', MessageKind.response),
  reconnectRequest('RECONNECT_REQUEST', MessageKind.command),
  reconnectAccepted('RECONNECT_ACCEPTED', MessageKind.response),
  reconnectRejected('RECONNECT_REJECTED', MessageKind.response),
  leaveRoom('LEAVE_ROOM', MessageKind.command),
  ping('PING', MessageKind.command),
  pong('PONG', MessageKind.response),

  // --- lobby ---
  playerJoined('PLAYER_JOINED', MessageKind.event),
  playerLeft('PLAYER_LEFT', MessageKind.event),
  playerReady('PLAYER_READY', MessageKind.event),
  setReady('SET_READY', MessageKind.command),
  updateProfile('UPDATE_PROFILE', MessageKind.command),
  kickPlayer('KICK_PLAYER', MessageKind.command),
  closeRoom('CLOSE_ROOM', MessageKind.command),
  roomClosed('ROOM_CLOSED', MessageKind.event),

  // --- seating ---
  seatAssignmentStart('SEAT_ASSIGNMENT_START', MessageKind.command),
  seatAssignmentStarted('SEAT_ASSIGNMENT_STARTED', MessageKind.event),
  seatClaim('SEAT_CLAIM', MessageKind.command),
  seatAssigned('SEAT_ASSIGNED', MessageKind.event),
  seatUndo('SEAT_UNDO', MessageKind.command),
  seatReset('SEAT_RESET', MessageKind.command),
  seatReorder('SEAT_REORDER', MessageKind.command),
  seatConfirm('SEAT_CONFIRM', MessageKind.command),
  seatOrderConfirmed('SEAT_ORDER_CONFIRMED', MessageKind.event),

  // --- game lifecycle ---
  selectGame('SELECT_GAME', MessageKind.command),
  gameSelected('GAME_SELECTED', MessageKind.event),
  startGame('START_GAME', MessageKind.command),
  gameStarted('GAME_STARTED', MessageKind.event),
  gameCommand('GAME_COMMAND', MessageKind.command),
  gameEvent('GAME_EVENT', MessageKind.event),
  gamePaused('GAME_PAUSED', MessageKind.event),
  gameResumed('GAME_RESUMED', MessageKind.event),
  gameFinished('GAME_FINISHED', MessageKind.event),
  abortGame('ABORT_GAME', MessageKind.command),
  returnToLobby('RETURN_TO_LOBBY', MessageKind.command),

  // --- state sync ---
  stateSnapshot('STATE_SNAPSHOT', MessageKind.snapshot),
  privateStateSnapshot('PRIVATE_STATE_SNAPSHOT', MessageKind.snapshot),
  requestSnapshot('REQUEST_SNAPSHOT', MessageKind.command),
  commandAck('COMMAND_ACK', MessageKind.response),

  // --- error ---
  error('ERROR', MessageKind.error);

  const MessageType(this.wireName, this.kind);

  final String wireName;
  final MessageKind kind;

  static final Map<String, MessageType> _byWire = {
    for (final t in MessageType.values) t.wireName: t,
  };

  /// Returns null for unknown wire names (caller must answer with ERROR).
  static MessageType? fromWire(String name) => _byWire[name];
}
