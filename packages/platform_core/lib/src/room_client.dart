import 'dart:async';
import 'dart:math';

import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';

import 'credentials.dart';
import 'timings.dart';

/// [RoomClientState.lastError] value set when the host removed this player
/// with a kick (as opposed to a voluntary leave or the room closing).
const kKickedReason = 'KICKED';

enum ConnectionStatus {
  /// Not joined or resumed yet.
  idle,
  connecting,
  connected,

  /// Link lost; backing off before the next RECONNECT attempt.
  reconnecting,

  /// Room closed by the host, or the player was removed. Terminal.
  closed,

  /// Reconnect was refused (window expired, token invalid). Terminal.
  failed,
}

enum CommandStatus {
  /// Host accepted the command (COMMAND_ACK status accepted).
  accepted,

  /// Host had already processed this commandId (COMMAND_ACK status duplicate).
  duplicate,

  /// Host rejected the command with [CommandResult.errorCode].
  rejected,

  /// No answer after all attempts.
  timeout,

  /// Not connected when the command was sent.
  notConnected,
}

class CommandResult {
  const CommandResult({
    required this.commandId,
    required this.status,
    this.errorCode,
    this.message = '',
    this.attempts = 1,
  });

  final String commandId;
  final CommandStatus status;
  final ErrorCode? errorCode;
  final String message;
  final int attempts;

  bool get succeeded =>
      status == CommandStatus.accepted || status == CommandStatus.duplicate;
}

/// Immutable snapshot of what the client knows.
class RoomClientState {
  const RoomClientState({
    this.status = ConnectionStatus.idle,
    this.roomId,
    this.playerId,
    this.isHost = false,
    this.room,
    this.privateView,
    this.privateSessionId,
    this.stateVersion = 0,
    this.lastError,
  });

  final ConnectionStatus status;
  final String? roomId;
  final String? playerId;
  final bool isHost;

  /// Public room state, from the latest STATE_SNAPSHOT.
  final RoomSnapshot? room;

  /// This player's private game view. Only ever holds this player's data.
  final Map<String, dynamic>? privateView;
  final String? privateSessionId;

  final int stateVersion;

  /// Last unsolicited error from the host (not tied to a pending command).
  final String? lastError;

  RoomClientState copyWith({
    ConnectionStatus? status,
    String? roomId,
    String? playerId,
    bool? isHost,
    RoomSnapshot? room,
    Map<String, dynamic>? privateView,
    String? privateSessionId,
    bool clearPrivateView = false,
    int? stateVersion,
    String? lastError,
    bool clearError = false,
  }) {
    return RoomClientState(
      status: status ?? this.status,
      roomId: roomId ?? this.roomId,
      playerId: playerId ?? this.playerId,
      isHost: isHost ?? this.isHost,
      room: room ?? this.room,
      privateView:
          clearPrivateView ? null : (privateView ?? this.privateView),
      privateSessionId:
          clearPrivateView ? null : (privateSessionId ?? this.privateSessionId),
      stateVersion: stateVersion ?? this.stateVersion,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

/// A non-state room event (player joined, ready changed, game selected, ...).
class RoomEventMessage {
  const RoomEventMessage(this.type, this.payload, {this.sequence});
  final MessageType type;
  final Map<String, dynamic> payload;
  final int? sequence;
}

class _Pending {
  _Pending(this.commandId);
  final String commandId;
  final Completer<Envelope> completer = Completer<Envelope>();
}

/// Client side of the room protocol. One instance per device connection.
///
/// Identity is the authenticated connection: after JOIN or RESUME the host
/// binds this connection to a playerId, and this client never sends its own.
///
/// The host's own UI uses a RoomClient connected over loopback with the
/// host secret, so it goes through the same pipeline as remote players.
class RoomClient {
  RoomClient({
    required ClientTransport transport,
    RoomTimings timings = const RoomTimings(),
    MessageFactory? factory,
    int Function()? clock,
    bool startTimers = false,
  })  : _transport = transport,
        _timings = timings,
        _now = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
        _factory = factory ?? MessageFactory(clock: clock),
        _startTimers = startTimers {
    _subs.add(_transport.incomingMessages.listen(_onText));
    _subs.add(_transport.connectionState.listen(_onTransportState));
    if (_startTimers) {
      _timer = Timer.periodic(_timings.tickInterval, (_) => tick());
    }
  }

  final ClientTransport _transport;
  final RoomTimings _timings;
  final int Function() _now;
  final MessageFactory _factory;
  final bool _startTimers;

  final EnvelopeCodec _codec = const EnvelopeCodec();
  final StreamController<RoomClientState> _state =
      StreamController<RoomClientState>.broadcast();
  final StreamController<GameEventPayload> _gameEvents =
      StreamController<GameEventPayload>.broadcast();
  final StreamController<RoomEventMessage> _roomEvents =
      StreamController<RoomEventMessage>.broadcast();
  final List<StreamSubscription<dynamic>> _subs = [];
  final Map<String, _Pending> _pendingCommands = {};

  Timer? _timer;
  RoomClientState _current = const RoomClientState();

  // Session context for the current link.
  RoomCredentials? _credentials;
  Completer<Envelope>? _handshake;
  int _lastSeq = 0;
  int _lastRecvMs = 0;
  int _pingSentMs = 0;
  int _backoffMs = 0;
  int _nextAttemptMs = 0;
  bool _attempting = false;
  bool _disposed = false;
  bool _intentionalClose = false;

  RoomClientState get current => _current;
  Stream<RoomClientState> get state => _state.stream;

  /// Game events for this player's view (already filtered by the host).
  Stream<GameEventPayload> get gameEvents => _gameEvents.stream;

  /// Lobby and seating events. Full state is always in [state].
  Stream<RoomEventMessage> get roomEvents => _roomEvents.stream;

  /// Credentials for resuming later. Null until joined.
  RoomCredentials? get credentials => _credentials;

  /// Joins a room from a scanned invite. Throws [RoomJoinException].
  Future<RoomCredentials> join({
    required RoomInvite invite,
    required PlayerProfile profile,
    required String clientInstanceId,
    String? hostSecret,
  }) async {
    _ensureUsable();
    _set(_current.copyWith(status: ConnectionStatus.connecting, clearError: true));
    final accepted = await _openAndHandshake(
      ConnectTarget(
        hosts: invite.hosts,
        port: invite.port,
        secure: invite.secure,
        certFingerprint: invite.certFingerprint,
        nearbyName: invite.nearbyName,
        timeout: _timings.handshakeTimeout,
      ),
      _factory.build(
        MessageType.joinRequest,
        roomId: invite.roomId,
        payload: JoinRequestPayload(
          joinToken: invite.joinToken,
          profile: profile,
          clientInstanceId: clientInstanceId,
          hostSecret: hostSecret,
        ).toJson(),
      ),
      accepted: MessageType.joinAccepted,
      rejected: MessageType.joinRejected,
    );
    final payload = JoinAcceptedPayload.fromJson(accepted.payload);
    final creds = RoomCredentials(
      roomId: invite.roomId,
      playerId: payload.playerId,
      reconnectToken: payload.reconnectToken,
      clientInstanceId: clientInstanceId,
      hosts: invite.hosts,
      port: invite.port,
      secure: invite.secure,
      certFingerprint: invite.certFingerprint,
      nearbyName: invite.nearbyName,
    );
    _adopt(creds, payload, accepted);
    return creds;
  }

  /// Resumes a previous seat after a link loss or app restart.
  /// Throws [RoomJoinException] when the host refuses.
  Future<RoomCredentials> resume(RoomCredentials creds) async {
    _ensureUsable();
    _set(_current.copyWith(status: ConnectionStatus.connecting, clearError: true));
    final accepted = await _openAndHandshake(
      ConnectTarget(
        hosts: creds.hosts,
        port: creds.port,
        secure: creds.secure,
        certFingerprint: creds.certFingerprint,
        nearbyName: creds.nearbyName,
        timeout: _timings.handshakeTimeout,
      ),
      _factory.build(
        MessageType.reconnectRequest,
        roomId: creds.roomId,
        sessionId: _knownSessionId(),
        payload: ReconnectRequestPayload(
          playerId: creds.playerId,
          reconnectToken: creds.reconnectToken,
          clientInstanceId: creds.clientInstanceId,
          lastReceivedSequence: _lastSeq,
          stateVersion: _current.stateVersion,
        ).toJson(),
      ),
      accepted: MessageType.reconnectAccepted,
      rejected: MessageType.reconnectRejected,
    );
    final payload = JoinAcceptedPayload.fromJson(accepted.payload);
    final next = creds.copyWith(
      reconnectToken: payload.reconnectToken,
      hosts: _transport.connectedHost == null
          ? creds.hosts
          : [_transport.connectedHost!],
    );
    _adopt(next, payload, accepted);
    return next;
  }

  // ---------------------------------------------------------------------------
  // Command API
  // ---------------------------------------------------------------------------

  /// Sends one command with a fresh commandId and waits for the host reply.
  Future<CommandResult> sendCommand(
    MessageType type, {
    Map<String, dynamic> payload = const {},
    String? turnId,
  }) {
    return _sendWithRetries(
      commandId: _factory.newId(),
      type: type,
      payload: payload,
      turnId: turnId,
    );
  }

  /// Sends a game command. Retries reuse the same [commandId] so the host
  /// and the game session can deduplicate. Pass [commandId] to re-send an
  /// earlier command after a crash.
  Future<CommandResult> sendGameCommand({
    required String gameId,
    required String type,
    Map<String, dynamic> data = const {},
    String? turnId,
    String? commandId,
  }) {
    return _sendWithRetries(
      commandId: commandId ?? _factory.newId(),
      type: MessageType.gameCommand,
      payload: GameCommandPayload(gameId: gameId, type: type, data: data)
          .toJson(),
      turnId: turnId,
    );
  }

  Future<CommandResult> setReady(bool ready) =>
      sendCommand(MessageType.setReady, payload: {'ready': ready});

  Future<CommandResult> updateProfile(PlayerProfile profile) =>
      sendCommand(MessageType.updateProfile, payload: profile.toJson());

  Future<CommandResult> selectGame(String gameId) =>
      sendCommand(MessageType.selectGame, payload: {'gameId': gameId});

  Future<CommandResult> startSeatAssignment() =>
      sendCommand(MessageType.seatAssignmentStart);

  Future<CommandResult> claimSeat() => sendCommand(MessageType.seatClaim);

  Future<CommandResult> undoSeat() => sendCommand(MessageType.seatUndo);

  Future<CommandResult> resetSeats() => sendCommand(MessageType.seatReset);

  Future<CommandResult> reorderSeats(List<String> order) => sendCommand(
      MessageType.seatReorder,
      payload: SeatReorderPayload(order: order).toJson());

  Future<CommandResult> confirmSeats() => sendCommand(MessageType.seatConfirm);

  Future<CommandResult> startGame() => sendCommand(MessageType.startGame);

  Future<CommandResult> abortGame() => sendCommand(MessageType.abortGame);

  Future<CommandResult> returnToLobby() =>
      sendCommand(MessageType.returnToLobby);

  Future<CommandResult> kick(String playerId) => sendCommand(
      MessageType.kickPlayer,
      payload: KickPlayerPayload(playerId: playerId).toJson());

  Future<CommandResult> leave() => sendCommand(MessageType.leaveRoom);

  Future<CommandResult> closeRoom() => sendCommand(MessageType.closeRoom);

  /// Asks the host for a full STATE_SNAPSHOT and private view.
  Future<CommandResult> requestSnapshot() =>
      sendCommand(MessageType.requestSnapshot);

  // ---------------------------------------------------------------------------
  // Timers
  // ---------------------------------------------------------------------------

  /// Drives heartbeat, timeout detection and reconnect backoff.
  void tick() {
    if (_disposed || _credentials == null) return;
    final now = _now();
    switch (_current.status) {
      case ConnectionStatus.connected:
        if (now - _lastRecvMs > _timings.heartbeatTimeout.inMilliseconds) {
          _linkLost();
          return;
        }
        if (now - _lastRecvMs >= _timings.heartbeatInterval.inMilliseconds &&
            now - _pingSentMs >= _timings.heartbeatInterval.inMilliseconds) {
          _pingSentMs = now;
          _sendRaw(_factory.build(MessageType.ping));
        }
      case ConnectionStatus.reconnecting:
        if (!_attempting && now >= _nextAttemptMs) {
          unawaited(_attemptReconnect());
        }
      case ConnectionStatus.idle:
      case ConnectionStatus.connecting:
      case ConnectionStatus.closed:
      case ConnectionStatus.failed:
        break;
    }
  }

  /// Leaves the room locally, cancels timers and closes the transport.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _intentionalClose = true;
    for (final p in _pendingCommands.values) {
      if (!p.completer.isCompleted) {
        p.completer.completeError(StateError('disposed'));
      }
    }
    _pendingCommands.clear();
    final h = _handshake;
    if (h != null && !h.isCompleted) {
      h.completeError(StateError('disposed'));
    }
    try {
      await _transport.disconnect();
    } on Object {
      // Already closed.
    }
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    await _transport.dispose();
    await _state.close();
    await _gameEvents.close();
    await _roomEvents.close();
  }

  // ---------------------------------------------------------------------------
  // Internals: connection and handshake
  // ---------------------------------------------------------------------------

  void _ensureUsable() {
    if (_disposed) throw StateError('RoomClient disposed');
    // A reconnecting client still holds credentials; resume() is its own
    // re-entry path, so only a live (connected/connecting) session blocks it.
    if (_credentials != null &&
        _current.status != ConnectionStatus.closed &&
        _current.status != ConnectionStatus.failed &&
        _current.status != ConnectionStatus.reconnecting) {
      throw StateError('RoomClient already joined');
    }
  }

  Future<Envelope> _openAndHandshake(
    ConnectTarget target,
    Envelope request, {
    required MessageType accepted,
    required MessageType rejected,
  }) async {
    _intentionalClose = false;
    try {
      await _transport.connect(target);
    } on TransportException catch (e) {
      _set(_current.copyWith(status: ConnectionStatus.idle));
      throw RoomJoinException(_connectFailureCode(e.failure), e.toString());
    }
    final completer = Completer<Envelope>();
    _handshake = completer;
    _lastRecvMs = _now();
    _sendRaw(request);
    try {
      final reply = await completer.future.timeout(_timings.handshakeTimeout);
      if (reply.messageType == accepted) return reply;
      final err = ErrorPayload.fromJson(reply.payload);
      throw RoomJoinException(ErrorCode.fromWire(err.code), err.message);
    } on TimeoutException {
      await _dropLink();
      _set(_current.copyWith(status: ConnectionStatus.idle));
      throw const RoomJoinException(ErrorCode.internal, 'handshake timeout');
    } on RoomJoinException {
      await _dropLink();
      _set(_current.copyWith(status: ConnectionStatus.idle));
      rethrow;
    } finally {
      if (identical(_handshake, completer)) _handshake = null;
    }
  }

  void _adopt(RoomCredentials creds, JoinAcceptedPayload payload, Envelope env) {
    _credentials = creds;
    _lastSeq = 0;
    _backoffMs = 0;
    _lastRecvMs = _now();
    _pingSentMs = 0;
    _set(RoomClientState(
      status: ConnectionStatus.connected,
      roomId: creds.roomId,
      playerId: payload.playerId,
      isHost: payload.isHost,
      room: payload.room,
      stateVersion: env.stateVersion ?? 0,
    ));
  }

  void _onTransportState(TransportConnectionState s) {
    if (_disposed || _intentionalClose || _credentials == null) return;
    if (s == TransportConnectionState.disconnected &&
        _current.status == ConnectionStatus.connected) {
      _linkLost();
    }
  }

  void _linkLost() {
    _failPendingCommands(CommandStatus.notConnected);
    final h = _handshake;
    if (h != null && !h.isCompleted) {
      h.completeError(const RoomJoinException(ErrorCode.internal, 'link lost'));
    }
    _backoffMs = _timings.reconnectBackoffMin.inMilliseconds;
    _nextAttemptMs = _now();
    _set(_current.copyWith(
      status: ConnectionStatus.reconnecting,
      clearPrivateView: true,
    ));
    unawaited(_dropLink());
  }

  Future<void> _attemptReconnect() async {
    final creds = _credentials;
    if (creds == null || _attempting) return;
    _attempting = true;
    try {
      await resume(creds);
      _set(_current.copyWith(clearError: true));
      await _requestFreshState();
    } on RoomJoinException catch (e) {
      if (_isTerminal(e.code)) {
        _credentials = null;
        _set(_current.copyWith(
          status: e.code == ErrorCode.roomClosed ||
                  e.code == ErrorCode.notAllowed
              ? ConnectionStatus.closed
              : ConnectionStatus.failed,
          lastError: e.code.wire,
          clearPrivateView: true,
        ));
        return;
      }
      _scheduleBackoff();
    } on Object {
      _scheduleBackoff();
    } finally {
      _attempting = false;
    }
  }

  Future<void> _requestFreshState() async {
    _sendRaw(_factory.build(MessageType.requestSnapshot,
        roomId: _credentials?.roomId));
  }

  void _scheduleBackoff() {
    final cap = _timings.reconnectBackoffMax.inMilliseconds;
    _backoffMs = min(cap, max(_backoffMs * 2, 1));
    _nextAttemptMs = _now() + _backoffMs;
    _set(_current.copyWith(status: ConnectionStatus.reconnecting));
  }

  /// Maps a transport connect failure onto the protocol error a joiner sees.
  static ErrorCode _connectFailureCode(TransportFailure failure) {
    switch (failure) {
      case TransportFailure.timeout:
        return ErrorCode.connectionTimeout;
      case TransportFailure.unreachable:
      case TransportFailure.refused:
      case TransportFailure.closed:
      case TransportFailure.notConnected:
        return ErrorCode.hostUnreachable;
      case TransportFailure.certificateMismatch:
        return ErrorCode.certificateMismatch;
      case TransportFailure.permissionDenied:
        return ErrorCode.networkPermissionDenied;
      case TransportFailure.bindFailed:
        return ErrorCode.internal;
    }
  }

  /// Game session this client last saw, sent so the host can detect that the
  /// session changed while the client was away.
  String? _knownSessionId() =>
      _current.room?.game?.sessionId ?? _current.privateSessionId;

  bool _isTerminal(ErrorCode code) {
    switch (code) {
      case ErrorCode.roomClosed:
      case ErrorCode.unknownPlayer:
      case ErrorCode.invalidReconnectToken:
      case ErrorCode.reconnectWindowExpired:
      case ErrorCode.notAllowed:
      case ErrorCode.sessionMismatch:
        return true;
      default:
        return false;
    }
  }

  Future<void> _dropLink() async {
    try {
      await _transport.disconnect();
    } on Object {
      // Already down.
    }
  }

  // ---------------------------------------------------------------------------
  // Internals: incoming
  // ---------------------------------------------------------------------------

  void _onText(String text) {
    if (_disposed) return;
    _lastRecvMs = _now();
    switch (_codec.decode(text)) {
      case DecodeFailure():
        return;
      case DecodeOk(:final envelope):
        _dispatch(envelope);
    }
  }

  void _dispatch(Envelope env) {
    final type = env.messageType;

    // Handshake replies.
    if (_handshake != null &&
        (type == MessageType.joinAccepted ||
            type == MessageType.reconnectAccepted ||
            type == MessageType.joinRejected ||
            type == MessageType.reconnectRejected)) {
      final h = _handshake!;
      if (!h.isCompleted) h.complete(env);
      return;
    }

    switch (type) {
      case MessageType.pong:
        return;
      case MessageType.commandAck:
        final ack = CommandAckPayload.fromJson(env.payload);
        _resolve(
          ack.commandId,
          CommandResult(
            commandId: ack.commandId,
            status: ack.status == 'duplicate'
                ? CommandStatus.duplicate
                : CommandStatus.accepted,
          ),
        );
        return;
      case MessageType.error:
        final err = ErrorPayload.fromJson(env.payload);
        final cid = env.commandId ?? err.relatesTo;
        if (cid != null && _pendingCommands.containsKey(cid)) {
          final code = ErrorCode.fromWire(err.code);
          _resolve(
            cid,
            CommandResult(
              commandId: cid,
              status: CommandStatus.rejected,
              errorCode: code,
              message: err.message,
            ),
          );
        } else {
          _set(_current.copyWith(lastError: err.code));
        }
        return;
      case MessageType.roomClosed:
        _intentionalClose = true;
        _credentials = null;
        _failPendingCommands(CommandStatus.notConnected);
        _set(_current.copyWith(
            status: ConnectionStatus.closed, clearPrivateView: true));
        unawaited(_dropLink());
        return;
      default:
        break;
    }

    if (!_acceptSequence(env)) return;

    // The host removed us (leave or kick). The host disconnects after the
    // broadcast, so this must not look like a link loss: go closed instead of
    // reconnecting. Pending commands are left alone so the leave ACK can land.
    if (type == MessageType.playerLeft &&
        env.payload['playerId'] == _current.playerId) {
      _intentionalClose = true;
      _credentials = null;
      final kicked = env.payload['reason'] == 'kicked';
      _set(_current.copyWith(
        status: ConnectionStatus.closed,
        clearPrivateView: true,
        lastError: kicked ? kKickedReason : null,
      ));
      return;
    }

    switch (type) {
      case MessageType.stateSnapshot:
        final room = RoomSnapshot.fromJson(env.payload);
        _set(_current.copyWith(
          room: room,
          stateVersion: env.stateVersion ?? _current.stateVersion,
        ));
        final game = room.game;
        if (game == null && _current.privateView != null) {
          _set(_current.copyWith(clearPrivateView: true));
        }
      case MessageType.privateStateSnapshot:
        final pv = PrivateSnapshotPayload.fromJson(env.payload);
        _set(_current.copyWith(
          privateView: pv.view,
          privateSessionId: pv.sessionId,
        ));
      case MessageType.gameEvent:
        _gameEvents.add(GameEventPayload.fromJson(env.payload));
      case MessageType.gameStarted:
      case MessageType.gameFinished:
      case MessageType.gamePaused:
      case MessageType.gameResumed:
      case MessageType.gameSelected:
      case MessageType.playerJoined:
      case MessageType.playerLeft:
      case MessageType.playerReady:
      case MessageType.seatAssignmentStarted:
      case MessageType.seatAssigned:
      case MessageType.seatOrderConfirmed:
        _roomEvents.add(RoomEventMessage(type, env.payload,
            sequence: env.sequence));
        if (type == MessageType.gameFinished &&
            env.payload['aborted'] == true) {
          _set(_current.copyWith(clearPrivateView: true));
        }
      default:
        break;
    }
  }

  /// Drops stale sequenced messages and asks for a snapshot on a gap.
  bool _acceptSequence(Envelope env) {
    final seq = env.sequence;
    if (seq == null) return true;
    if (env.kind != MessageKind.event && env.kind != MessageKind.snapshot) {
      return true;
    }
    if (seq <= _lastSeq) return false;
    final gap = seq > _lastSeq + 1;
    _lastSeq = seq;
    if (gap) {
      _sendRaw(_factory.build(MessageType.requestSnapshot,
          roomId: _credentials?.roomId));
    }
    return true;
  }

  // ---------------------------------------------------------------------------
  // Internals: commands
  // ---------------------------------------------------------------------------

  Future<CommandResult> _sendWithRetries({
    required String commandId,
    required MessageType type,
    required Map<String, dynamic> payload,
    String? turnId,
  }) {
    return (() async {
      if (_credentials == null ||
          _current.status != ConnectionStatus.connected) {
        return CommandResult(
            commandId: commandId, status: CommandStatus.notConnected);
      }
      final pending = _pendingCommands.putIfAbsent(
          commandId, () => _Pending(commandId));
      final envelope = _factory.build(
        type,
        roomId: _credentials!.roomId,
        commandId: commandId,
        turnId: turnId,
        payload: payload,
      );
      var attempts = 0;
      try {
        while (attempts < _timings.commandMaxAttempts) {
          attempts++;
          if (_current.status != ConnectionStatus.connected) {
            return CommandResult(
              commandId: commandId,
              status: CommandStatus.notConnected,
              attempts: attempts,
            );
          }
          _sendRaw(envelope);
          try {
            final reply = await pending.completer.future
                .timeout(_timings.commandTimeout);
            // Reply carries the result for this commandId.
            return _resultFrom(reply, commandId, attempts);
          } on TimeoutException {
            continue;
          }
        }
        return CommandResult(
          commandId: commandId,
          status: CommandStatus.timeout,
          attempts: attempts,
        );
      } finally {
        _pendingCommands.remove(commandId);
      }
    })();
  }

  CommandResult _resultFrom(Envelope reply, String commandId, int attempts) {
    if (reply.messageType == MessageType.error) {
      final err = ErrorPayload.fromJson(reply.payload);
      return CommandResult(
        commandId: commandId,
        status: CommandStatus.rejected,
        errorCode: ErrorCode.fromWire(err.code),
        message: err.message,
        attempts: attempts,
      );
    }
    final ack = CommandAckPayload.fromJson(reply.payload);
    return CommandResult(
      commandId: commandId,
      status: ack.status == 'duplicate'
          ? CommandStatus.duplicate
          : CommandStatus.accepted,
      attempts: attempts,
    );
  }

  /// Completes a pending command with an ACK or ERROR envelope-like result.
  void _resolve(String commandId, CommandResult result) {
    final p = _pendingCommands[commandId];
    if (p == null || p.completer.isCompleted) return;
    final env = _factory.build(
      result.status == CommandStatus.rejected
          ? MessageType.error
          : MessageType.commandAck,
      commandId: commandId,
      payload: result.status == CommandStatus.rejected
          ? ErrorPayload(
              code: (result.errorCode ?? ErrorCode.internal).wire,
              message: result.message,
              relatesTo: commandId,
            ).toJson()
          : CommandAckPayload(
              commandId: commandId,
              status: result.status == CommandStatus.duplicate
                  ? 'duplicate'
                  : 'accepted',
            ).toJson(),
    );
    p.completer.complete(env);
  }

  void _failPendingCommands(CommandStatus status) {
    for (final p in _pendingCommands.values.toList()) {
      if (p.completer.isCompleted) continue;
      p.completer.complete(_factory.build(
        MessageType.error,
        commandId: p.commandId,
        payload: ErrorPayload(
          code: ErrorCode.internal.wire,
          message: status.name,
          relatesTo: p.commandId,
        ).toJson(),
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // Internals: sending and state
  // ---------------------------------------------------------------------------

  void _sendRaw(Envelope env) {
    try {
      _transport.send(env.encode());
    } on TransportException {
      // Link is down; tick() or the state listener handles recovery.
    }
  }

  void _set(RoomClientState next) {
    _current = next;
    if (!_state.isClosed) _state.add(next);
  }
}
