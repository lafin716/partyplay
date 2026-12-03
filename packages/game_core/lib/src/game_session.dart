import 'game_engine.dart';

enum GameSessionPhase { created, running, paused, finished, cleanedUp }

/// Event after the session stamped it with a monotonic id.
class StampedEvent {
  const StampedEvent(this.eventId, this.event);
  final String eventId;
  final GameEvent event;
}

sealed class CommandOutcome {
  const CommandOutcome();
}

/// Command applied; [events] must be delivered after the new state is
/// committed (already true when this is returned).
class CommandAccepted extends CommandOutcome {
  const CommandAccepted(this.events);
  final List<StampedEvent> events;
}

/// Same commandId seen before; nothing changed (idempotent retry).
class CommandDuplicate extends CommandOutcome {
  const CommandDuplicate(this.previous);

  /// The original outcome (accepted or rejected) for the client's benefit.
  final CommandOutcome previous;
}

class CommandRejected extends CommandOutcome {
  const CommandRejected(this.rejection);
  final CommandRejection rejection;
}

/// Runs one game instance on the host: owns the engine state, enforces the
/// lifecycle (init → run ⇄ pause → finish → cleanup), idempotency, input lock
/// and event numbering. Not thread-safe by design: the caller (room host)
/// feeds it from a single serialized queue.
class GameSession {
  GameSession({
    required this.sessionId,
    required this.engine,
    required this.setup,
    required GameContext Function() contextFactory,
    int Function()? clock,
    this.maxRememberedCommands = 512,
  })  : _ctx = contextFactory,
        _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String sessionId;
  final GameEngine engine;
  final GameSetup setup;
  final int maxRememberedCommands;
  final GameContext Function() _ctx;
  final int Function() _clock;

  GameSessionPhase _phase = GameSessionPhase.created;
  GameState? _state;
  int _eventSeq = 0;
  int _stateVersion = 0;
  int _inputLockedUntil = 0;
  final Map<String, CommandOutcome> _seen = {};
  final List<String> _seenOrder = [];

  GameSessionPhase get phase => _phase;
  GameState get state {
    final s = _state;
    if (s == null) throw StateError('session not started');
    return s;
  }

  /// Incremented on every committed change.
  int get stateVersion => _stateVersion;

  /// Epoch ms until which turn commands are refused (0 = not locked).
  int get inputLockedUntil => _inputLockedUntil;
  String? get currentTurnId => _state == null ? null : engine.currentTurnId(state);
  GameResult? get result => _state == null ? null : engine.result(state);

  List<StampedEvent> start() {
    if (_phase != GameSessionPhase.created) {
      throw StateError('already started');
    }
    final t = engine.init(setup, _ctx());
    _phase = GameSessionPhase.running;
    return _commit(t);
  }

  CommandOutcome handle(GameCommand cmd) {
    // Idempotency is per player: another player reusing the same commandId
    // must not have its command swallowed as a "duplicate".
    final key = '${cmd.playerId}\u0000${cmd.commandId}';
    final prev = _seen[key];
    if (prev != null) return CommandDuplicate(prev);

    final CommandOutcome out;
    final rejection = _precheck(cmd) ?? engine.validate(state, cmd);
    if (rejection != null) {
      out = CommandRejected(rejection);
      // Rejections caused by transient conditions are not remembered so a
      // retry after resume/unlock can succeed.
      if (rejection.code == 'GAME_PAUSED' || rejection.code == 'INPUT_LOCKED') {
        return out;
      }
    } else {
      out = CommandAccepted(_commit(engine.apply(state, cmd, _ctx())));
    }
    _remember(key, out);
    return out;
  }

  CommandRejection? _precheck(GameCommand cmd) {
    switch (_phase) {
      case GameSessionPhase.created:
      case GameSessionPhase.cleanedUp:
        return const CommandRejection('INVALID_STATE', 'session not running');
      case GameSessionPhase.paused:
        return const CommandRejection('GAME_PAUSED', 'game is paused');
      case GameSessionPhase.finished:
      case GameSessionPhase.running:
        break;
    }
    if (!setup.players.any((p) => p.playerId == cmd.playerId)) {
      return const CommandRejection('NOT_ALLOWED', 'not a participant');
    }
    if (_phase == GameSessionPhase.running && _clock() < _inputLockedUntil) {
      return const CommandRejection('INPUT_LOCKED', 'animation in progress');
    }
    return null;
  }

  void pause() {
    if (_phase != GameSessionPhase.running) return;
    _state = engine.onPause(state);
    _phase = GameSessionPhase.paused;
    _stateVersion++;
  }

  List<StampedEvent> resume() {
    if (_phase != GameSessionPhase.paused) return const [];
    _phase = GameSessionPhase.running;
    _inputLockedUntil = 0;
    return _commit(engine.onResume(state, _ctx()));
  }

  /// Force-finish (e.g. host aborts). Normal completion happens implicitly
  /// when the engine reports a result.
  void finish() {
    if (_phase == GameSessionPhase.cleanedUp) return;
    _phase = GameSessionPhase.finished;
    _stateVersion++;
  }

  void cleanup() {
    _phase = GameSessionPhase.cleanedUp;
    _seen.clear();
    _seenOrder.clear();
  }

  Map<String, dynamic> publicView() => engine.publicView(state);
  Map<String, dynamic> privateView(String playerId) =>
      engine.privateView(state, playerId);

  List<StampedEvent> _commit(GameTransition t) {
    assert(() {
      engine.checkInvariants(t.state);
      return true;
    }());
    _state = t.state;
    _stateVersion++;
    if (t.inputLock > Duration.zero) {
      _inputLockedUntil = _clock() + t.inputLock.inMilliseconds;
    }
    if (engine.result(t.state) != null &&
        _phase == GameSessionPhase.running) {
      _phase = GameSessionPhase.finished;
    }
    return [
      for (final e in t.events) StampedEvent('$sessionId-${++_eventSeq}', e),
    ];
  }

  void _remember(String id, CommandOutcome out) {
    _seen[id] = out;
    _seenOrder.add(id);
    if (_seenOrder.length > maxRememberedCommands) {
      _seen.remove(_seenOrder.removeAt(0));
    }
  }
}
