import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:game_core/game_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_core/transport_core.dart';

import 'command_queue.dart';
import 'seat_manager.dart';
import 'timings.dart';

/// Default number of seated players, host included.
const int kDefaultMaxPlayers = 8;

const int _maxNicknameLength = 20;
const int _maxAvatarIdLength = 64;
const int _maxRememberedCommands = 512;

enum _Phase { lobby, seating, inGame, result, closed }

/// Internal control-flow exception carrying a protocol error.
class _Fail implements Exception {
  const _Fail(this.code, [this.message = '']);
  final ErrorCode code;
  final String message;
}

class _Player {
  _Player({
    required this.playerId,
    required this.nickname,
    required this.avatarId,
    required this.isHost,
    required this.clientInstanceId,
    required this.reconnectTokenHash,
  });

  final String playerId;
  final bool isHost;
  final String clientInstanceId;
  String nickname;
  String avatarId;
  /// SHA-256 hex of the current reconnect token. The plain token is only
  /// ever sent to the owning client and never stored.
  String reconnectTokenHash;
  bool ready = false;
  bool kicked = false;
  bool expired = false;

  /// Currently attached peer, or null while detached (grace running).
  PeerId? peer;
  int? disconnectedAt;
}

class _Outcome {
  _Outcome.accepted()
      : ok = true,
        code = null,
        message = '';
  _Outcome.rejected(ErrorCode this.code, this.message) : ok = false;

  final bool ok;
  final ErrorCode? code;
  final String message;
}

class _RateWindow {
  _RateWindow(this.start);
  int start;
  int count = 0;
}

/// Host-authoritative room. Owns the lobby, seating, game lifecycle and the
/// per-player connection bookkeeping. The host's own UI joins through a
/// loopback [RoomClient] so it goes through the same command pipeline.
///
/// Time is injected ([clock]) and periodic work is driven by [tick]. Set
/// [startTimers] to have the host call [tick] on [RoomTimings.tickInterval].
class RoomHost {
  RoomHost({
    required HostTransport transport,
    required GameRegistry registry,
    this.maxPlayers = kDefaultMaxPlayers,
    RoomTimings timings = const RoomTimings(),
    MessageFactory? factory,
    int Function()? clock,
    RandomSource? random,
    bool startTimers = false,
  })  : _transport = transport,
        _registry = registry,
        _timings = timings,
        _now = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
        _factory = factory ?? MessageFactory(clock: clock),
        _random = random ?? SecureRandomSource(),
        _startTimers = startTimers;

  final HostTransport _transport;
  final GameRegistry _registry;
  final RoomTimings _timings;
  final int Function() _now;
  final MessageFactory _factory;
  final RandomSource _random;
  final bool _startTimers;
  final int maxPlayers;

  final EnvelopeCodec _codec = const EnvelopeCodec();
  final CommandQueue _queue = CommandQueue();
  final Random _secureRandom = Random.secure();

  HostConfig _config = const HostConfig();
  HostEndpoint? _endpoint;
  String? _roomId;
  String? _hostSecret;
  String? _joinToken;
  int _joinTokenIssuedAt = 0;
  bool _started = false;
  _Phase _phase = _Phase.lobby;
  int _version = 0;

  // Roster. Insertion order == join order.
  final Map<String, _Player> _players = {};
  final Map<String, _Player> _departed = {};
  final Set<String> _kickedInstances = {};

  final SeatManager _seats = SeatManager();
  String? _selectedGameId;
  String? _gameId;
  GameSession? _session;
  Map<String, dynamic>? _lastResult;
  String? _lastResultGameId;

  // Connection bookkeeping.
  final Map<PeerId, String> _peerPlayer = {};
  final Map<PeerId, int> _peerSeq = {};
  final Map<PeerId, int> _peerLastSeen = {};
  final Map<PeerId, int> _pending = {};
  final Map<PeerId, _RateWindow> _rate = {};

  // Command idempotency memory (transient rejections are never stored).
  final Map<String, _Outcome> _outcomes = {};
  final List<String> _outcomeOrder = [];

  final List<StreamSubscription<dynamic>> _subs = [];
  Timer? _timer;

  bool get isRunning => _started && _phase != _Phase.closed;
  String? get roomId => _roomId;

  /// Host secret for the loopback host client. Never sent to other peers.
  String? get hostSecret => _hostSecret;

  /// Public room state, identical to what STATE_SNAPSHOT carries.
  RoomSnapshot get snapshot => _snapshot();

  /// Current room state version (stamped on outgoing messages).
  int get stateVersion => _version;

  RoomInvite get invite {
    final e = _endpoint;
    if (e == null || _roomId == null || _joinToken == null) {
      throw StateError('RoomHost not running');
    }
    return RoomInvite(
      protocolVersion: kProtocolVersion,
      roomId: _roomId!,
      hosts: e.addresses,
      port: e.port,
      joinToken: _joinToken!,
      maxPlayers: maxPlayers,
      secure: e.secure,
      certFingerprint: e.certFingerprint,
      nearbyName: e.nearbyName,
    );
  }

  /// Opens the room on the transport and returns the invite to show as QR.
  Future<RoomInvite> start(HostConfig config) async {
    if (_started) throw StateError('RoomHost already started');
    _started = true;
    _config = config;
    _endpoint = await _transport.startHost(config);
    _roomId = _factory.newId();
    _hostSecret = _token();
    _joinToken = _token();
    _joinTokenIssuedAt = _now();
    _subs.add(_transport.connectionEvents.listen(_onConnectionEvent));
    _subs.add(_transport.incomingMessages.listen(_onIncoming));
    if (_startTimers) {
      _timer = Timer.periodic(_timings.tickInterval, (_) => tick());
    }
    return invite;
  }

  /// Invalidates the current join token and issues a new one.
  RoomInvite rotateJoinToken() {
    if (_phase == _Phase.closed) throw StateError('room closed');
    _joinToken = _token();
    _joinTokenIssuedAt = _now();
    return invite;
  }

  /// Drives heartbeat timeouts, handshake timeouts and grace expiry.
  void tick() {
    if (_phase == _Phase.closed) return;
    final now = _now();

    for (final e in _pending.entries.toList()) {
      if (now - e.value > _timings.handshakeTimeout.inMilliseconds) {
        _pending.remove(e.key);
        _disconnectLater(e.key, reason: PeerCloseReason.timeout);
      }
    }

    for (final peer in _peerPlayer.keys.toList()) {
      final last = _peerLastSeen[peer] ?? now;
      if (now - last > _timings.heartbeatTimeout.inMilliseconds) {
        _detach(peer);
        _disconnectLater(peer, reason: PeerCloseReason.timeout);
      }
    }

    final grace = _timings.reconnectGrace.inMilliseconds;
    for (final p in _players.values.toList()) {
      final since = p.disconnectedAt;
      if (p.peer == null && since != null && now - since >= grace) {
        _expire(p);
      }
    }
  }

  /// Ends the room: notifies every peer, disconnects them and stops the host.
  Future<void> closeRoom({String reason = 'host_closed'}) async {
    if (_phase == _Phase.closed) return;
    _touch();
    _phase = _Phase.closed;
    final attached = _peerPlayer.keys.toList();
    for (final peer in attached) {
      _sendSeq(peer, MessageType.roomClosed,
          RoomClosedPayload(reason: reason).toJson());
    }
    _session?.cleanup();
    _session = null;
    _timer?.cancel();
    _timer = null;
    // Let the ROOM_CLOSED frames leave before the links are torn down.
    await Future<void>.delayed(Duration.zero);
    final links = {...attached, ..._pending.keys};
    _peerPlayer.clear();
    _pending.clear();
    for (final peer in links) {
      try {
        await _transport.disconnectPeer(peer, reason: PeerCloseReason.hostStopped);
      } on Object {
        // Peer already gone.
      }
    }
    await _transport.stopHost();
    // Revoke every credential: nothing issued by this room can be replayed.
    _joinToken = null;
    _hostSecret = null;
    for (final p in [..._players.values, ..._departed.values]) {
      p.reconnectTokenHash = '';
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    _timer = null;
    if (_phase != _Phase.closed && _started) {
      await closeRoom(reason: 'host_closed');
    }
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    await _transport.dispose();
  }

  // ---------------------------------------------------------------------------
  // Transport events
  // ---------------------------------------------------------------------------

  void _onConnectionEvent(PeerConnectionEvent e) {
    if (_phase == _Phase.closed) return;
    switch (e) {
      case PeerConnected():
        _pending[e.peerId] = _now();
        _peerLastSeen[e.peerId] = _now();
      case PeerDisconnected():
        _pending.remove(e.peerId);
        _detach(e.peerId);
    }
  }

  void _onIncoming(IncomingMessage m) {
    if (_phase == _Phase.closed) return;
    final peer = m.peerId;
    final now = _now();
    _peerLastSeen[peer] = now;
    if (!_withinRate(peer, now)) {
      _sendDirect(peer, MessageType.error,
          ErrorPayload(code: ErrorCode.rateLimited.wire).toJson());
      return;
    }
    switch (_codec.decode(m.text)) {
      case DecodeFailure(:final code, :final detail, :final messageId):
        _sendDirect(
            peer,
            MessageType.error,
            ErrorPayload(
                    code: code.wire, message: detail, relatesTo: messageId)
                .toJson());
      case DecodeOk(:final envelope):
        unawaited(_queue.run(() async => _dispatch(peer, envelope)));
    }
  }

  bool _withinRate(PeerId peer, int now) {
    final w = _rate.putIfAbsent(peer, () => _RateWindow(now));
    if (now - w.start >= 1000) {
      w.start = now;
      w.count = 0;
    }
    w.count++;
    return w.count <= _config.maxMessagesPerSecond;
  }

  // ---------------------------------------------------------------------------
  // Dispatch
  // ---------------------------------------------------------------------------

  void _dispatch(PeerId peer, Envelope env) {
    if (_phase == _Phase.closed) return;
    try {
      switch (env.messageType) {
        case MessageType.ping:
          _sendDirect(peer, MessageType.pong, const {});
          return;
        case MessageType.joinRequest:
          _handleJoin(peer, env);
          return;
        case MessageType.reconnectRequest:
          _handleReconnect(peer, env);
          return;
        default:
          break;
      }
      final pid = _peerPlayer[peer];
      final actor = pid == null ? null : _players[pid];
      if (actor == null) {
        _sendDirect(
            peer,
            MessageType.error,
            ErrorPayload(
                    code: ErrorCode.notAuthenticated.wire,
                    message: 'join the room first',
                    relatesTo: env.commandId)
                .toJson());
        return;
      }
      if (env.kind != MessageKind.command) {
        _sendDirect(
            peer,
            MessageType.error,
            ErrorPayload(
                    code: ErrorCode.notAllowed.wire,
                    message: 'not a command',
                    relatesTo: env.commandId)
                .toJson());
        return;
      }
      _runCommand(peer, actor, env);
    } on Object {
      _sendDirect(peer, MessageType.error,
          ErrorPayload(code: ErrorCode.internal.wire).toJson());
    }
  }

  void _runCommand(PeerId peer, _Player actor, Envelope env) {
    final commandId = env.commandId;
    if (commandId == null || commandId.isEmpty) {
      _sendError(peer, ErrorCode.malformedMessage, 'commandId required', null);
      return;
    }
    // Keyed per player so one peer cannot shadow another's commandId.
    final key = '${actor.playerId}\u0000$commandId';
    final prior = _outcomes[key];
    if (prior != null) {
      if (prior.ok) {
        _sendAck(peer, commandId, 'duplicate');
      } else {
        _sendError(peer, prior.code!, prior.message, commandId);
      }
      return;
    }
    try {
      _execute(actor, env);
      _remember(key, _Outcome.accepted());
      _sendAck(peer, commandId, 'accepted');
    } on _Fail catch (f) {
      _fail(peer, key, commandId, f.code, f.message);
    } on SeatingException catch (s) {
      _fail(peer, key, commandId, s.code, s.message);
    }
  }

  void _fail(PeerId peer, String key, String commandId, ErrorCode code,
      String message) {
    if (code != ErrorCode.gamePaused && code != ErrorCode.inputLocked) {
      _remember(key, _Outcome.rejected(code, message));
    }
    _sendError(peer, code, message, commandId);
  }

  void _execute(_Player actor, Envelope env) {
    final p = env.payload;
    switch (env.messageType) {
      case MessageType.setReady:
        _setReady(actor, _parse(() => SetReadyPayload.fromJson(p)).ready);
      case MessageType.updateProfile:
        _updateProfile(actor, _parse(() => PlayerProfile.fromJson(p)));
      case MessageType.selectGame:
        _selectGame(
            actor, _parse(() => SelectGamePayload.fromJson(p)).gameId);
      case MessageType.seatAssignmentStart:
        _seatAssignmentStart(actor);
      case MessageType.seatClaim:
        _seatClaim(actor);
      case MessageType.seatUndo:
        _requireHost(actor);
        _requirePhase(_Phase.seating);
        _seats.undo();
        _touchAndBroadcast();
      case MessageType.seatReset:
        _requireHost(actor);
        _requirePhase(_Phase.seating);
        _seats.reset();
        _touchAndBroadcast();
      case MessageType.seatReorder:
        _requireHost(actor);
        _requirePhase(_Phase.seating);
        _seats.reorder(_parse(() => SeatReorderPayload.fromJson(p)).order);
        _touchAndBroadcast();
      case MessageType.seatConfirm:
        _seatConfirm(actor);
      case MessageType.startGame:
        _startGame(actor);
      case MessageType.abortGame:
        _requireHost(actor);
        if (_session == null) {
          throw const _Fail(ErrorCode.invalidState, 'no game in progress');
        }
        _abortGame(reason: 'host_aborted');
        _broadcastState();
      case MessageType.returnToLobby:
        _returnToLobby(actor);
      case MessageType.gameCommand:
        _gameCommand(actor, env);
      case MessageType.kickPlayer:
        _kick(actor, _parse(() => KickPlayerPayload.fromJson(p)).playerId);
      case MessageType.leaveRoom:
        _leave(actor);
      case MessageType.closeRoom:
        _requireHost(actor);
        // Defer so the COMMAND_ACK reaches the host's loopback client before
        // ROOM_CLOSED tears down its link.
        unawaited(Future<void>.delayed(
            Duration.zero, () => closeRoom(reason: 'host_closed')));
      case MessageType.requestSnapshot:
        _sendFullStateTo(_peerOf(actor));
      default:
        throw const _Fail(ErrorCode.notAllowed, 'unsupported command');
    }
  }

  T _parse<T>(T Function() f) {
    try {
      return f();
    } on Object {
      throw const _Fail(ErrorCode.malformedMessage, 'bad payload');
    }
  }

  void _requireHost(_Player actor) {
    if (!actor.isHost) throw const _Fail(ErrorCode.notAllowed, 'host only');
  }

  void _requirePhase(_Phase expected) {
    if (_phase != expected) {
      throw _Fail(
          expected == _Phase.seating
              ? ErrorCode.seatingNotActive
              : ErrorCode.invalidState,
          'wrong phase');
    }
  }

  PeerId _peerOf(_Player p) {
    final peer = p.peer;
    if (peer == null) throw const _Fail(ErrorCode.notAuthenticated);
    return peer;
  }

  /// Transport peer currently bound to [playerId], or null when detached or
  /// unknown. Diagnostic helper for tests and the host UI.
  PeerId? peerIdOf(String playerId) => _players[playerId]?.peer;

  // ---------------------------------------------------------------------------
  // Join / reconnect
  // ---------------------------------------------------------------------------

  void _handleJoin(PeerId peer, Envelope env) {
    void reject(ErrorCode code, [String message = '']) => _sendDirect(
        peer,
        MessageType.joinRejected,
        ErrorPayload(code: code.wire, message: message).toJson());

    if (_phase == _Phase.closed) {
      reject(ErrorCode.roomClosed);
      return;
    }
    if (_peerPlayer.containsKey(peer)) {
      reject(ErrorCode.notAllowed, 'already joined');
      return;
    }
    final JoinRequestPayload req;
    try {
      req = JoinRequestPayload.fromJson(env.payload);
    } on Object {
      reject(ErrorCode.malformedMessage);
      return;
    }
    final nickname = req.profile.nickname.trim();
    if (nickname.isEmpty ||
        nickname.length > _maxNicknameLength ||
        req.profile.avatarId.isEmpty ||
        req.profile.avatarId.length > _maxAvatarIdLength) {
      reject(ErrorCode.invalidProfile);
      return;
    }
    if (req.joinToken != _joinToken) {
      reject(ErrorCode.invalidJoinToken);
      return;
    }
    if (_isJoinTokenExpired()) {
      reject(ErrorCode.joinTokenExpired);
      return;
    }
    if (_kickedInstances.contains(req.clientInstanceId)) {
      reject(ErrorCode.notAllowed, 'removed from this room');
      return;
    }
    final isHostJoin = req.hostSecret != null;
    if (isHostJoin && req.hostSecret != _hostSecret) {
      reject(ErrorCode.notAllowed, 'bad host secret');
      return;
    }

    // A device that is already a player must take its seat back through
    // RECONNECT_REQUEST, which proves the per-player reconnect token. The
    // client-supplied clientInstanceId is an identifier, not a credential,
    // so JOIN never reattaches by it (T15 finding). No new player is created
    // either, so a repeated QR scan still cannot duplicate a seat.
    if (_byInstance(req.clientInstanceId) != null) {
      reject(ErrorCode.notAllowed, 'already in room; reconnect instead');
      return;
    }

    if (isHostJoin && _players.values.any((p) => p.isHost)) {
      reject(ErrorCode.notAllowed, 'host already in room');
      return;
    }
    if (_phase == _Phase.inGame || _phase == _Phase.result) {
      reject(ErrorCode.roomNotJoinable);
      return;
    }
    if (_players.length >= maxPlayers) {
      reject(ErrorCode.roomFull);
      return;
    }

    _touch();
    final playerToken = _token();
    final player = _Player(
      playerId: _factory.newId(),
      nickname: nickname,
      avatarId: req.profile.avatarId,
      isHost: isHostJoin,
      clientInstanceId: req.clientInstanceId,
      reconnectTokenHash: _hashToken(playerToken),
    );
    _players[player.playerId] = player;
    _invalidateSeating();
    _bind(peer, player);
    _sendDirect(
        peer,
        MessageType.joinAccepted,
        JoinAcceptedPayload(
          playerId: player.playerId,
          reconnectToken: playerToken,
          isHost: player.isHost,
          room: _snapshot(),
        ).toJson());
    _broadcastEvent(
      MessageType.playerJoined,
      PlayerEventPayload(playerId: player.playerId, nickname: player.nickname)
          .toJson(),
      except: peer,
    );
    _broadcastState();
  }

  void _handleReconnect(PeerId peer, Envelope env) {
    void reject(ErrorCode code, [String message = '']) => _sendDirect(
        peer,
        MessageType.reconnectRejected,
        ErrorPayload(code: code.wire, message: message).toJson());

    if (_phase == _Phase.closed) {
      reject(ErrorCode.roomClosed);
      return;
    }
    if (_peerPlayer.containsKey(peer)) {
      reject(ErrorCode.notAllowed, 'already connected');
      return;
    }
    final ReconnectRequestPayload req;
    try {
      req = ReconnectRequestPayload.fromJson(env.payload);
    } on Object {
      reject(ErrorCode.malformedMessage);
      return;
    }
    final p = _players[req.playerId] ?? _departed[req.playerId];
    if (p == null) {
      reject(ErrorCode.unknownPlayer);
      return;
    }
    if (!_constantTimeEquals(
            p.reconnectTokenHash, _hashToken(req.reconnectToken)) ||
        p.clientInstanceId != req.clientInstanceId) {
      reject(ErrorCode.invalidReconnectToken);
      return;
    }
    final session = _session;
    if (env.sessionId != null &&
        session != null &&
        env.sessionId != session.sessionId) {
      reject(ErrorCode.sessionMismatch, 'game session changed');
      return;
    }
    if (p.kicked) {
      reject(ErrorCode.notAllowed, 'removed from this room');
      return;
    }
    if (p.expired) {
      reject(ErrorCode.reconnectWindowExpired);
      return;
    }

    _touch();
    final oldPeer = p.peer;
    if (oldPeer != null) _replacePeer(oldPeer);
    final rotated = _issueReconnectToken(p);
    _bind(peer, p);
    _sendDirect(
        peer,
        MessageType.reconnectAccepted,
        JoinAcceptedPayload(
          playerId: p.playerId,
          reconnectToken: rotated,
          isHost: p.isHost,
          room: _snapshot(),
        ).toJson());
    _maybeResume();
    _sendPrivateSnapshotTo(peer, p.playerId);
    _broadcastState();
  }

  bool _isJoinTokenExpired() =>
      _now() - _joinTokenIssuedAt > _timings.joinTokenTtl.inMilliseconds;

  _Player? _byInstance(String instanceId) {
    for (final p in _players.values) {
      if (p.clientInstanceId == instanceId) return p;
    }
    return null;
  }

  void _bind(PeerId peer, _Player p) {
    _pending.remove(peer);
    _peerPlayer[peer] = p.playerId;
    _peerSeq[peer] = 0;
    _peerLastSeen[peer] = _now();
    p.peer = peer;
    p.disconnectedAt = null;
  }

  /// Drops the old link of a player that reattached from a new connection.
  void _replacePeer(PeerId oldPeer) {
    _unbind(oldPeer);
    _disconnectLater(oldPeer);
  }

  void _unbind(PeerId peer) {
    _peerPlayer.remove(peer);
    _peerSeq.remove(peer);
    _peerLastSeen.remove(peer);
    _pending.remove(peer);
    _rate.remove(peer);
  }

  /// Marks a player as detached and pauses a running game.
  void _detach(PeerId peer) {
    _pending.remove(peer);
    final pid = _peerPlayer[peer];
    _unbind(peer);
    if (pid == null) return;
    final p = _players[pid];
    if (p == null || p.peer != peer) return;
    p.peer = null;
    p.disconnectedAt = _now();
    _touch();
    final s = _session;
    if (s != null && s.phase == GameSessionPhase.running) {
      s.pause();
      _broadcastEvent(MessageType.gamePaused, {
        'gameId': _gameId,
        'reason': 'player_disconnected',
        'playerId': pid,
      });
    }
    _broadcastState();
  }

  void _maybeResume() {
    final s = _session;
    if (s == null || s.phase != GameSessionPhase.paused) return;
    if (_detachedPlayers().isNotEmpty) return;
    final events = s.resume();
    _broadcastEvent(MessageType.gameResumed, {'gameId': _gameId});
    _emitGameEvents(events);
    _sendPrivateSnapshots();
  }

  List<_Player> _detachedPlayers() =>
      [for (final p in _players.values) if (p.peer == null) p];

  void _expire(_Player p) {
    _touch();
    _players.remove(p.playerId);
    p.expired = true;
    _departed[p.playerId] = p;
    if (p.isHost) {
      unawaited(closeRoom(reason: 'host_lost'));
      return;
    }
    _invalidateSeating();
    if (_session != null) {
      _abortGame(reason: 'player_timeout', playerId: p.playerId);
    }
    _broadcastEvent(
      MessageType.playerLeft,
      PlayerEventPayload(
              playerId: p.playerId, nickname: p.nickname, reason: 'timeout')
          .toJson(),
    );
    _broadcastState();
  }

  // ---------------------------------------------------------------------------
  // Lobby / seating
  // ---------------------------------------------------------------------------

  void _setReady(_Player actor, bool ready) {
    if (_phase != _Phase.lobby) {
      throw const _Fail(ErrorCode.invalidState, 'ready only in lobby');
    }
    _touch();
    actor.ready = ready;
    _broadcastEvent(MessageType.playerReady,
        {'playerId': actor.playerId, 'ready': ready});
    _broadcastState();
  }

  void _updateProfile(_Player actor, PlayerProfile profile) {
    if (_phase != _Phase.lobby) {
      throw const _Fail(ErrorCode.invalidState, 'profile only in lobby');
    }
    final nickname = profile.nickname.trim();
    if (nickname.isEmpty ||
        nickname.length > _maxNicknameLength ||
        profile.avatarId.isEmpty ||
        profile.avatarId.length > _maxAvatarIdLength) {
      throw const _Fail(ErrorCode.invalidProfile);
    }
    _touch();
    actor.nickname = nickname;
    actor.avatarId = profile.avatarId;
    _broadcastState();
  }

  void _selectGame(_Player actor, String gameId) {
    _requireHost(actor);
    if (_phase != _Phase.lobby) {
      throw const _Fail(ErrorCode.invalidState, 'select only in lobby');
    }
    if (_registry.byId(gameId) == null) {
      throw const _Fail(ErrorCode.unknownGame);
    }
    _touch();
    _selectedGameId = gameId;
    _broadcastEvent(MessageType.gameSelected, {'gameId': gameId});
    _broadcastState();
  }

  void _seatAssignmentStart(_Player actor) {
    _requireHost(actor);
    if (_phase != _Phase.lobby) {
      throw const _Fail(ErrorCode.invalidState, 'seating only from lobby');
    }
    final roster = _players.keys.toList();
    _touch();
    _seats.start(roster);
    _phase = _Phase.seating;
    _broadcastEvent(
        MessageType.seatAssignmentStarted, {'order': roster});
    _broadcastState();
  }

  void _seatClaim(_Player actor) {
    _requirePhase(_Phase.seating);
    _touch();
    _seats.claim(actor.playerId);
    _broadcastEvent(MessageType.seatAssigned, {
      'playerId': actor.playerId,
      'seatIndex': _seats.seatOf(actor.playerId),
    });
    _broadcastState();
  }

  void _seatConfirm(_Player actor) {
    _requireHost(actor);
    _requirePhase(_Phase.seating);
    _touch();
    _seats.confirm();
    _phase = _Phase.lobby;
    _broadcastEvent(MessageType.seatOrderConfirmed, {'order': _seats.order});
    _broadcastState();
  }

  /// Seating is tied to the roster. Any roster change drops it.
  void _invalidateSeating() {
    _seats.invalidate();
    if (_phase == _Phase.seating) _phase = _Phase.lobby;
  }

  void _kick(_Player actor, String targetId) {
    _requireHost(actor);
    if (_phase == _Phase.inGame) {
      throw const _Fail(ErrorCode.invalidState, 'cannot kick during a game');
    }
    final target = _players[targetId];
    if (target == null) throw const _Fail(ErrorCode.unknownPlayer);
    if (target.isHost) throw const _Fail(ErrorCode.notAllowed, 'host');
    _removePlayer(target, reason: 'kicked', kicked: true);
  }

  void _leave(_Player actor) {
    if (actor.isHost) {
      unawaited(closeRoom(reason: 'host_left'));
      return;
    }
    if (_phase == _Phase.inGame) {
      throw const _Fail(ErrorCode.invalidState, 'cannot leave during a game');
    }
    _removePlayer(actor, reason: 'left');
  }

  void _removePlayer(_Player p,
      {required String reason, bool kicked = false}) {
    _touch();
    _players.remove(p.playerId);
    if (kicked) {
      p.kicked = true;
      _departed[p.playerId] = p;
      _kickedInstances.add(p.clientInstanceId);
    }
    _invalidateSeating();
    // Broadcast while the peer is still attached so the target sees it too.
    _broadcastEvent(
      MessageType.playerLeft,
      PlayerEventPayload(
              playerId: p.playerId, nickname: p.nickname, reason: reason)
          .toJson(),
    );
    final peer = p.peer;
    if (peer != null) {
      _unbind(peer);
      p.peer = null;
      _disconnectLater(peer);
    }
    _broadcastState();
  }

  // ---------------------------------------------------------------------------
  // Game lifecycle
  // ---------------------------------------------------------------------------

  void _startGame(_Player actor) {
    _requireHost(actor);
    if (_phase != _Phase.lobby) {
      throw const _Fail(ErrorCode.invalidState, 'not in lobby');
    }
    if (!_seats.confirmed) {
      throw const _Fail(ErrorCode.invalidState, 'seating not confirmed');
    }
    final gameId = _selectedGameId;
    if (gameId == null) {
      throw const _Fail(ErrorCode.invalidState, 'no game selected');
    }
    final module = _registry.byId(gameId);
    if (module == null) throw const _Fail(ErrorCode.unknownGame);
    final order = _seats.order;
    if (!module.definition.supportsPlayerCount(order.length)) {
      throw const _Fail(ErrorCode.playerCountUnsupported);
    }
    if (_players.values.any((p) => !p.ready)) {
      throw const _Fail(ErrorCode.playersNotReady);
    }

    final sessionId = _factory.newId();
    final setup = GameSetup(
      sessionId: sessionId,
      players: [
        for (var i = 0; i < order.length; i++)
          GamePlayer(
            playerId: order[i],
            seatIndex: i,
            nickname: _players[order[i]]!.nickname,
          ),
      ],
    );
    final session = GameSession(
      sessionId: sessionId,
      engine: module.createEngine(),
      setup: setup,
      contextFactory: () => GameContext(random: _random, nowMs: _now()),
      clock: _now,
    );
    _touch();
    final events = session.start();
    _session = session;
    _gameId = gameId;
    _phase = _Phase.inGame;
    _lastResult = null;
    _lastResultGameId = null;
    _broadcastEvent(MessageType.gameStarted, _snapshot().game!.toJson());
    _emitGameEvents(events);
    _afterGameChange();
  }

  void _gameCommand(_Player actor, Envelope env) {
    final s = _session;
    if (s == null || _phase != _Phase.inGame) {
      throw const _Fail(ErrorCode.invalidState, 'no game in progress');
    }
    final payload = _parse(() => GameCommandPayload.fromJson(env.payload));
    if (payload.gameId != _gameId) {
      throw const _Fail(ErrorCode.invalidCommand, 'wrong game');
    }
    final outcome = s.handle(GameCommand(
      commandId: env.commandId!,
      playerId: actor.playerId,
      type: payload.type,
      data: payload.data,
      turnId: env.turnId,
    ));
    switch (outcome) {
      case CommandRejected(:final rejection):
        throw _Fail(ErrorCode.fromWire(rejection.code), rejection.message);
      case CommandAccepted(:final events):
        _touch();
        _emitGameEvents(events);
        _afterGameChange();
      case CommandDuplicate():
        break;
    }
  }

  void _afterGameChange() {
    final s = _session;
    if (s != null && s.phase == GameSessionPhase.finished) {
      _finishGame();
    } else {
      _sendPrivateSnapshots();
    }
    _broadcastState();
  }

  void _finishGame() {
    final s = _session!;
    final result = s.result;
    _lastResult = result?.toJson();
    _lastResultGameId = _gameId;
    _phase = _Phase.result;
    _broadcastEvent(MessageType.gameFinished, {
      'gameId': _gameId,
      'aborted': false,
      'result': _lastResult ?? const <String, dynamic>{},
    });
    s.cleanup();
    _session = null;
    _gameId = null;
  }

  void _abortGame({required String reason, String? playerId}) {
    _session?.cleanup();
    _session = null;
    _gameId = null;
    _lastResult = null;
    _lastResultGameId = null;
    _phase = _Phase.lobby;
    for (final p in _players.values) {
      p.ready = false;
    }
    _seats.invalidate();
    _broadcastEvent(MessageType.gameFinished, {
      'aborted': true,
      'reason': reason,
      if (playerId != null) 'playerId': playerId,
    });
  }

  void _returnToLobby(_Player actor) {
    _requireHost(actor);
    if (_phase != _Phase.result) {
      throw const _Fail(ErrorCode.invalidState, 'no finished game');
    }
    _touch();
    _phase = _Phase.lobby;
    _lastResult = null;
    _lastResultGameId = null;
    for (final p in _players.values) {
      p.ready = false;
    }
    _seats.invalidate();
    _broadcastState();
  }

  void _emitGameEvents(List<StampedEvent> events) {
    final gameId = _gameId;
    if (gameId == null) return;
    for (final se in events) {
      for (final peer in _peerPlayer.keys.toList()) {
        final pid = _peerPlayer[peer]!;
        _sendSeq(
          peer,
          MessageType.gameEvent,
          GameEventPayload(
            gameId: gameId,
            eventId: se.eventId,
            type: se.event.type,
            data: se.event.dataFor(pid),
          ).toJson(),
        );
      }
    }
  }

  void _sendPrivateSnapshots() {
    for (final peer in _peerPlayer.keys.toList()) {
      _sendPrivateSnapshotTo(peer, _peerPlayer[peer]!);
    }
  }

  void _sendPrivateSnapshotTo(PeerId peer, String playerId) {
    final s = _session;
    final gameId = _gameId;
    if (s == null || gameId == null) return;
    if (!s.setup.players.any((p) => p.playerId == playerId)) return;
    _sendSeq(
      peer,
      MessageType.privateStateSnapshot,
      PrivateSnapshotPayload(
        sessionId: s.sessionId,
        gameId: gameId,
        view: s.privateView(playerId),
      ).toJson(),
    );
  }

  // ---------------------------------------------------------------------------
  // Snapshots and sending
  // ---------------------------------------------------------------------------

  RoomSnapshot _snapshot() {
    final now = _now();
    final s = _session;
    final grace = _timings.reconnectGrace.inMilliseconds;

    GameSessionSummary? game;
    PauseInfo? pause;
    if (s != null) {
      final paused = s.phase == GameSessionPhase.paused;
      game = GameSessionSummary(
        sessionId: s.sessionId,
        gameId: _gameId!,
        gameVersion: s.engine.definition.gameVersion,
        status: paused ? GameSessionStatus.paused : GameSessionStatus.running,
        publicState: s.publicView(),
        inputLockedUntil:
            s.inputLockedUntil > now ? s.inputLockedUntil : null,
      );
      if (paused) {
        final waiting = _detachedPlayers();
        int? deadline;
        for (final p in waiting) {
          final d = p.disconnectedAt! + grace;
          if (deadline == null || d < deadline) deadline = d;
        }
        pause = PauseInfo(
          reason: 'player_disconnected',
          waitingForPlayerIds: [for (final p in waiting) p.playerId],
          graceDeadline: deadline,
        );
      }
    }

    return RoomSnapshot(
      roomId: _roomId ?? '',
      hostPlayerId: _players.values
              .where((p) => p.isHost)
              .map((p) => p.playerId)
              .firstOrNull ??
          '',
      maxPlayers: maxPlayers,
      phase: switch (_phase) {
        _Phase.seating => RoomPhase.seating,
        _Phase.inGame => RoomPhase.inGame,
        _Phase.result => RoomPhase.result,
        _Phase.lobby || _Phase.closed => RoomPhase.lobby,
      },
      players: [
        for (final p in _players.values)
          PlayerSummary(
            playerId: p.playerId,
            nickname: p.nickname,
            avatarId: p.avatarId,
            isHost: p.isHost,
            ready: p.ready,
            connection: p.peer != null
                ? PlayerConnection.connected
                : PlayerConnection.reconnecting,
            seatIndex: _seats.seatOf(p.playerId),
          ),
      ],
      seating: SeatingState(
        active: _seats.active,
        order: _seats.order,
        confirmed: _seats.confirmed,
      ),
      selectedGameId: _selectedGameId,
      game: game,
      pause: pause,
      lastResult: _lastResult,
      lastResultGameId: _lastResultGameId,
    );
  }

  void _touch() => _version++;

  void _touchAndBroadcast() {
    _touch();
    _broadcastState();
  }

  void _broadcastState() {
    final json = _snapshot().toJson();
    for (final peer in _peerPlayer.keys.toList()) {
      _sendSeq(peer, MessageType.stateSnapshot, json);
    }
  }

  void _sendFullStateTo(PeerId peer) {
    _sendSeq(peer, MessageType.stateSnapshot, _snapshot().toJson());
    _sendPrivateSnapshotTo(peer, _peerPlayer[peer]!);
  }

  void _broadcastEvent(MessageType type, Map<String, dynamic> payload,
      {PeerId? except}) {
    for (final peer in _peerPlayer.keys.toList()) {
      if (peer == except) continue;
      _sendSeq(peer, type, payload);
    }
  }

  void _sendAck(PeerId peer, String commandId, String status) {
    _sendDirect(peer, MessageType.commandAck,
        CommandAckPayload(commandId: commandId, status: status).toJson(),
        commandId: commandId);
  }

  void _sendError(
      PeerId peer, ErrorCode code, String message, String? commandId) {
    _sendDirect(
        peer,
        MessageType.error,
        ErrorPayload(
                code: code.wire,
                message: message,
                relatesTo: commandId)
            .toJson(),
        commandId: commandId);
  }

  /// Direct, unsequenced reply to one peer (responses and errors).
  void _sendDirect(PeerId peer, MessageType type, Map<String, dynamic> payload,
      {String? commandId}) {
    _transport.sendToPeer(
      peer,
      _factory
          .build(type,
              payload: payload,
              roomId: _roomId,
              commandId: commandId,
              stateVersion: _version)
          .encode(),
    );
  }

  /// Sequenced message (events and snapshots) with a per-recipient counter.
  void _sendSeq(PeerId peer, MessageType type, Map<String, dynamic> payload) {
    final seq = (_peerSeq[peer] ?? 0) + 1;
    _peerSeq[peer] = seq;
    _transport.sendToPeer(
      peer,
      _factory
          .build(type,
              payload: payload,
              roomId: _roomId,
              sessionId: _session?.sessionId,
              sequence: seq,
              stateVersion: _version)
          .encode(),
    );
  }

  void _disconnectLater(PeerId peer,
      {PeerCloseReason reason = PeerCloseReason.normal}) {
    // Deferred so frames queued just before (kick, close) still get out.
    unawaited(Future<void>.delayed(Duration.zero)
        .then((_) => _transport.disconnectPeer(peer, reason: reason))
        .catchError((Object _) {}));
  }

  void _remember(String commandId, _Outcome outcome) {
    _outcomes[commandId] = outcome;
    _outcomeOrder.add(commandId);
    if (_outcomeOrder.length > _maxRememberedCommands) {
      _outcomes.remove(_outcomeOrder.removeAt(0));
    }
  }

  String _token() {
    final bytes = List<int>.generate(32, (_) => _secureRandom.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Rotates [p]'s reconnect token; stores only its hash and returns the
  /// plain token for the owning client.
  String _issueReconnectToken(_Player p) {
    final token = _token();
    p.reconnectTokenHash = _hashToken(token);
    return token;
  }
}

String _hashToken(String token) =>
    sha256.convert(utf8.encode(token)).toString();

/// Compares without early exit so timing does not reveal the matching prefix.
bool _constantTimeEquals(String a, String b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
  }
  return diff == 0;
}
