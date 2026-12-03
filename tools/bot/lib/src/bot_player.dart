import 'dart:async';
import 'dart:math';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';
import 'package:transport_websocket/transport_websocket.dart';

import 'bot_policy.dart';
import 'stats.dart';

/// Error codes a bot can legitimately receive during play. They are counted
/// but do not fail a run. INPUT_LOCKED is the Joker draw lock, STALE_TURN and
/// NOT_YOUR_TURN are races against the host, and GAME_PAUSED is a link drop.
const Set<ErrorCode> kExpectedPlayErrors = {
  ErrorCode.inputLocked,
  ErrorCode.staleTurn,
  ErrorCode.notYourTurn,
  ErrorCode.gamePaused,
};

/// Outcome counters for one or more bots.
class BotCounters {
  final Map<String, int> expected = {};
  final Map<String, int> knownGaps = {};
  final List<String> unexpected = [];
  int movesAccepted = 0;

  void merge(BotCounters other) {
    other.expected.forEach((k, v) => expected.update(k, (x) => x + v, ifAbsent: () => v));
    other.knownGaps.forEach((k, v) => knownGaps.update(k, (x) => x + v, ifAbsent: () => v));
    unexpected.addAll(other.unexpected);
    movesAccepted += other.movesAccepted;
  }
}

/// One headless player: a [RoomClient] over a real WebSocket, driven by a
/// [Timer].
///
/// Cadence (documented in tools/README.md):
/// * every [tickInterval] the timer calls `RoomClient.tick()` (heartbeat,
///   link-loss detection, reconnect backoff) and re-evaluates the policy;
/// * every state change from the client also re-evaluates the policy, so a
///   bot acts as soon as it is its turn;
/// * after INPUT_LOCKED the bot retries after [lockRetry].
class BotPlayer {
  BotPlayer({
    required this.name,
    required this.transport,
    required this.timings,
    required this.recorder,
    required this.counters,
    required Random random,
    this.think = const Duration(milliseconds: 40),
    this.lockRetry = const Duration(milliseconds: 150),
    this.autoLobby = false,
    this.log,
  })  : _random = random,
        _policy = BotPolicy(random),
        client = RoomClient(transport: transport, timings: timings, startTimers: false);

  final String name;
  final LanWebSocketClientTransport transport;
  final RoomTimings timings;
  final LatencyRecorder recorder;
  final BotCounters counters;
  final RoomClient client;
  final Duration think;
  final Duration lockRetry;

  /// When true, the bot readies up in the lobby and claims its own seat while
  /// seating is active. Remote guests (`join`) use this so the host's director
  /// does not have to drive them.
  final bool autoLobby;
  final void Function(String line)? log;

  final Random _random;
  bool _readyInFlight = false;
  bool _claimInFlight = false;
  final BotPolicy _policy;
  Timer? _timer;
  StreamSubscription<RoomClientState>? _stateSub;
  bool _acting = false;
  bool _disposed = false;

  String? get playerId => client.current.playerId;
  RoomSnapshot? get room => client.current.room;

  Future<void> join(
    RoomInvite invite, {
    String? hostSecret,
    String clientInstanceId = '',
  }) async {
    final sw = Stopwatch()..start();
    await client.join(
      invite: invite,
      profile: PlayerProfile(nickname: name, avatarId: 'bot'),
      clientInstanceId: clientInstanceId.isEmpty
          ? 'bot-${_random.nextInt(1 << 31).toRadixString(16)}'
          : clientInstanceId,
      hostSecret: hostSecret,
    );
    sw.stop();
    recorder.join(sw.elapsed);
    _start();
  }

  /// Starts the tick timer and the state listener. Called by [join].
  void _start() {
    _stateSub = client.state.listen((s) {
      _trackOwnDrop(s);
      _maybeAct();
    });
    _timer = Timer.periodic(timings.tickInterval, (_) {
      if (_disposed) return;
      client.tick();
      _maybeAct();
    });
  }

  void _maybeAct() {
    if (_disposed || _acting) return;
    if (client.current.status != ConnectionStatus.connected) return;
    final id = playerId;
    if (id == null) return;
    if (autoLobby && _lobbyStep(id)) return;
    final move = _policy.decide(state: client.current, playerId: id);
    if (move == null) return;
    _acting = true;
    Timer(think, () => _send(move));
  }

  /// Lobby actions for autoLobby bots. Returns true when an action was sent,
  /// so the policy is not consulted in the same pass.
  bool _lobbyStep(String id) {
    final room = client.current.room;
    if (room == null) return false;
    if (room.phase == RoomPhase.lobby) {
      final me = room.players.where((p) => p.playerId == id);
      final ready = me.isNotEmpty && me.first.ready;
      if (!ready && !_readyInFlight) {
        _readyInFlight = true;
        unawaited(client.setReady(true).whenComplete(() => _readyInFlight = false));
        return true;
      }
      return false;
    }
    if (room.phase == RoomPhase.seating && room.seating.active) {
      if (room.seating.order.contains(id) || _claimInFlight) return false;
      _claimInFlight = true;
      unawaited(client.claimSeat().whenComplete(() => _claimInFlight = false));
      return true;
    }
    return false;
  }

  Future<void> _send(BotMove move) async {
    if (_disposed) {
      _acting = false;
      return;
    }
    final sw = Stopwatch()..start();
    final CommandResult result;
    try {
      result = await client.sendGameCommand(
        gameId: move.gameId,
        type: move.type,
        data: move.data,
        turnId: move.turnId,
      );
    } finally {
      _acting = false;
    }
    sw.stop();
    if (result.succeeded) {
      counters.movesAccepted++;
      recorder.command(move.type, sw.elapsed);
      return;
    }
    // Our own dropLink() cut the socket around this command (sent in flight,
    // or in the short window before RoomClient notices the closed socket): the
    // client fails it locally as notConnected. Any notConnected outside a
    // self-inflicted drop window stays unexpected.
    if (result.status == CommandStatus.notConnected && _ownDropWindow) {
      _bump(counters.expected, 'notConnected(own drop)');
      return;
    }
    final code = result.errorCode;
    if (code != null && kExpectedPlayErrors.contains(code)) {
      _bump(counters.expected, code.wire);
      if (code == ErrorCode.inputLocked) {
        Timer(lockRetry, _maybeAct);
      }
      return;
    }
    _record(move.type, result);
  }

  /// Sends ACKNOWLEDGE_RESULT for the finished game. Under the current host
  /// the session is closed on finish, so the host answers INVALID_STATE. That is
  /// recorded as a known gap rather than an unexpected error (see T19).
  Future<CommandResult> acknowledgeResult(String gameId) async {
    final result = await client.sendGameCommand(
      gameId: gameId,
      type: 'ACKNOWLEDGE_RESULT',
      data: const {},
    );
    if (result.succeeded) {
      counters.movesAccepted++;
    } else if (result.errorCode == ErrorCode.invalidState) {
      _bump(counters.knownGaps, 'ACKNOWLEDGE_RESULT:INVALID_STATE');
    } else {
      _record('ACKNOWLEDGE_RESULT', result);
    }
    return result;
  }

  /// Simulates a dropped socket. RoomClient sees the link loss, pauses the
  /// game on the host, and reconnects with backoff on its own.
  Future<void> dropLink() {
    _ownDropWindow = true;
    _sawReconnecting = false;
    return transport.disconnect();
  }

  /// True from [dropLink] until the client is connected again after it.
  bool _ownDropWindow = false;
  bool _sawReconnecting = false;

  void _trackOwnDrop(RoomClientState s) {
    if (!_ownDropWindow) return;
    if (s.status == ConnectionStatus.reconnecting) _sawReconnecting = true;
    if (_sawReconnecting && s.status == ConnectionStatus.connected) {
      _ownDropWindow = false;
    }
  }

  void _record(String type, CommandResult r) {
    final code = r.errorCode?.wire ?? r.status.name;
    counters.unexpected.add('$name $type -> $code: ${r.message}');
    log?.call('[$name] UNEXPECTED $type -> $code: ${r.message}');
  }

  static void _bump(Map<String, int> m, String key) =>
      m.update(key, (v) => v + 1, ifAbsent: () => 1);

  /// Stops the timers and closes the socket. Deliberately does NOT call
  /// client.dispose(): that disposes the transport, and LanWebSocketClientTransport
  /// then closes its incoming controller while frames can still arrive, which
  /// throws "Cannot add new events after calling close" (transport_websocket
  /// defect, reported to team-lead). Without a listener the broadcast controller
  /// simply drops late frames. The RoomClient's own streams stay open; the bot
  /// is short-lived so this is harmless.
  Future<void> dispose() async {
    _disposed = true;
    _timer?.cancel();
    await _stateSub?.cancel();
    await transport.disconnect();
  }
}
