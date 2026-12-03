import 'package:game_core/game_core.dart';
import 'package:test/test.dart';

class _S extends GameState {
  const _S(this.count, this.turn, this.players);
  final int count;
  final int turn;
  final List<String> players;
  @override
  Map<String, dynamic> toJson() => {'count': count, 'turn': turn};
}

const _def = GameDefinition(
  gameId: 'counter',
  gameVersion: 1,
  displayName: 'Counter',
  description: 'test',
  thumbnail: '',
  minPlayers: 2,
  maxPlayers: 4,
  estimatedDuration: Duration(minutes: 1),
  category: GameCategory.test,
  supportsReconnect: true,
  settingsSchema: [
    GameSettingField(
        key: 'target',
        type: GameSettingType.integer,
        defaultValue: 3,
        labelKey: 'target',
        min: 1,
        max: 10),
  ],
);

class _Engine extends GameEngine {
  @override
  GameDefinition get definition => _def;
  @override
  GameTransition init(GameSetup setup, GameContext ctx) => GameTransition(
      _S(0, 0, [for (final p in setup.players) p.playerId]),
      const [GameEvent(type: 'STARTED')]);
  @override
  CommandRejection? validate(GameState state, GameCommand cmd) {
    final s = state as _S;
    if (s.count >= 3) return const CommandRejection('INVALID_STATE');
    if (s.players[s.turn % s.players.length] != cmd.playerId) {
      return const CommandRejection('NOT_YOUR_TURN');
    }
    if (cmd.turnId != currentTurnId(s)) {
      return const CommandRejection('STALE_TURN');
    }
    return null;
  }

  @override
  GameTransition apply(GameState state, GameCommand cmd, GameContext ctx) {
    final s = state as _S;
    return GameTransition(
        _S(s.count + 1, s.turn + 1, s.players),
        [
          GameEvent(
              type: 'INC',
              publicData: {'by': cmd.playerId},
              privateData: {
                cmd.playerId: {'secret': 1}
              })
        ],
        inputLock: const Duration(milliseconds: 100));
  }

  @override
  String? currentTurnId(GameState state) => 't${(state as _S).turn}';
  @override
  Map<String, dynamic> publicView(GameState state) => state.toJson();
  @override
  Map<String, dynamic> privateView(GameState state, String playerId) => {};
  @override
  GameResult? result(GameState state) {
    final s = state as _S;
    return s.count >= 3 ? GameResult(ranking: s.players) : null;
  }
}

class _Module extends GameModule {
  @override
  GameDefinition get definition => _def;
  @override
  GameEngine createEngine() => _Engine();
}

void main() {
  var now = 1000;
  GameSession newSession() => GameSession(
        sessionId: 's1',
        engine: _Engine(),
        setup: GameSetup(sessionId: 's1', players: const [
          GamePlayer(playerId: 'b', seatIndex: 1, nickname: 'B'),
          GamePlayer(playerId: 'a', seatIndex: 0, nickname: 'A'),
        ]),
        contextFactory: () =>
            GameContext(random: SeededRandomSource(1), nowMs: now),
        clock: () => now,
      );
  GameCommand cmd(String id, String p, String turn) =>
      GameCommand(commandId: id, playerId: p, type: 'INC', turnId: turn);

  test('setup sorts players by seat', () {
    final s = newSession();
    expect(s.setup.players.map((p) => p.playerId), ['a', 'b']);
  });

  test('lifecycle, idempotency, input lock, stale turn, finish', () {
    final s = newSession();
    expect(s.handle(cmd('x', 'a', 't0')), isA<CommandRejected>());
    final ev = s.start();
    expect(ev.single.eventId, 's1-1');
    expect(s.phase, GameSessionPhase.running);

    final r1 = s.handle(cmd('c1', 'a', 't0'));
    expect(r1, isA<CommandAccepted>());
    expect((r1 as CommandAccepted).events.single.eventId, 's1-2');
    expect(r1.events.single.event.dataFor('a')['private'], {'secret': 1});
    expect(r1.events.single.event.dataFor('b').containsKey('private'), false);

    // Duplicate: no state change.
    final v = s.stateVersion;
    expect(s.handle(cmd('c1', 'a', 't0')), isA<CommandDuplicate>());
    expect(s.stateVersion, v);

    // Input locked for 100ms; rejection not remembered.
    final locked = s.handle(cmd('c2', 'b', 't1'));
    expect((locked as CommandRejected).rejection.code, 'INPUT_LOCKED');
    now += 150;
    expect(s.handle(cmd('c2', 'b', 't1')), isA<CommandAccepted>());
    now += 150;

    // Wrong player / stale turn / non participant
    expect((s.handle(cmd('c3', 'b', 't2')) as CommandRejected).rejection.code,
        'NOT_YOUR_TURN');
    expect((s.handle(cmd('c4', 'a', 't1')) as CommandRejected).rejection.code,
        'STALE_TURN');
    expect((s.handle(cmd('c5', 'z', 't2')) as CommandRejected).rejection.code,
        'NOT_ALLOWED');

    // Pause blocks, resume allows.
    s.pause();
    expect((s.handle(cmd('c6', 'a', 't2')) as CommandRejected).rejection.code,
        'GAME_PAUSED');
    s.resume();
    expect(s.handle(cmd('c6', 'a', 't2')), isA<CommandAccepted>());
    expect(s.phase, GameSessionPhase.finished);
    expect(s.result!.ranking, ['a', 'b']);
    s.cleanup();
    expect(s.phase, GameSessionPhase.cleanedUp);
  });

  test('commandId idempotency is per player (no cross-player shadowing)', () {
    final s = newSession();
    s.start();
    expect(s.handle(cmd('same', 'a', 't0')), isA<CommandAccepted>());
    now += 150; // past the input lock
    // Player b reuses a's commandId: must run, not be swallowed as duplicate.
    expect(s.handle(cmd('same', 'b', 't1')), isA<CommandAccepted>());
    // A true retry by b is still a duplicate.
    expect(s.handle(cmd('same', 'b', 't1')), isA<CommandDuplicate>());
    now += 150;
  });

  test('registry + settings normalization', () {
    final reg = GameRegistry([_Module()]);
    expect(reg.byId('counter'), isNotNull);
    expect(() => reg.register(_Module()), throwsArgumentError);
    expect(reg.playableWith(5), isEmpty);
    expect(reg.playableWith(2).single.gameId, 'counter');
    expect(_def.normalizeSettings({'target': 99}), {'target': 3});
    expect(_def.normalizeSettings({'target': 5}), {'target': 5});
  });

  test('seeded random is reproducible, shuffle is a permutation', () {
    final a = [for (var i = 0; i < 53; i++) i];
    final b = [...a];
    SeededRandomSource(42).shuffle(a);
    SeededRandomSource(42).shuffle(b);
    expect(a, b);
    expect(a.toSet().length, 53);
    expect(SecureRandomSource().nextToken(16).length, 32);
  });
}
