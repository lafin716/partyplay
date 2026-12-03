import 'package:game_core/game_core.dart';

import 'joker_card.dart';
import 'joker_definition.dart';
import 'joker_invariants.dart';
import 'joker_pairs.dart';
import 'joker_rules.dart';
import 'joker_state.dart';

/// Host-side pause after every DRAW_CARD so clients can animate.
const Duration jokerInputLock = Duration(milliseconds: 900);

/// Pure Joker (Old Maid) rule engine. See docs/game-rules/JOKER_RULES.md.
class JokerEngine implements GameEngine {
  @override
  GameDefinition get definition => jokerDefinition;

  // ---------------------------------------------------------------- init

  @override
  GameTransition init(GameSetup setup, GameContext ctx) {
    final rules = JokerRules.fromSettings(
      jokerDefinition.normalizeSettings(setup.settings),
    );
    final players = setup.players;
    final n = players.length;

    final deck = createJokerDeck(ctx.random);
    final dealt = List.generate(n, (_) => <JokerCard>[]);
    for (var i = 0; i < deck.length; i++) {
      dealt[i % n].add(deck[i]);
    }

    final removed = <RemovedPair>[];
    final seats = <JokerSeat>[];
    for (var i = 0; i < n; i++) {
      final p = players[i];
      final split = splitPairs(p.playerId, dealt[i]);
      removed.addAll(split.pairs);
      seats.add(JokerSeat(
        playerId: p.playerId,
        seatIndex: p.seatIndex,
        nickname: p.nickname,
        hand: split.remaining,
      ));
    }

    final events = <GameEvent>[];
    for (final pair in removed) {
      events.add(GameEvent(type: 'PAIR_REMOVED', publicData: pair.toPublicJson()));
    }

    final finishOrder = <String>[];
    for (var i = 0; i < n; i++) {
      if (seats[i].hand.isEmpty) {
        finishOrder.add(seats[i].playerId);
        seats[i] = seats[i].copyWith(finishRank: finishOrder.length);
        events.add(_finishedEvent(seats[i].playerId, finishOrder.length));
      }
    }

    var state = JokerState(
      rules: rules,
      seats: seats,
      removedPairs: removed,
      finishOrder: finishOrder,
      turnNumber: 0,
      drawerIndex: -1,
      targetIndex: -1,
      handles: const {},
      handleOrder: const [],
      acks: const [],
      loserId: null,
      lastAction: null,
    );

    final unfinished = [for (var i = 0; i < n; i++) if (!seats[i].finished) i];
    if (unfinished.length <= 1) {
      state = _endGame(state, events);
      return GameTransition(state, events);
    }

    final startIdx = rules.startingPlayer == JokerStartingPlayer.random
        ? unfinished[ctx.random.nextInt(unfinished.length)]
        : unfinished.first;
    events.insert(
      0,
      GameEvent(type: 'GAME_STARTED', publicData: {
        'playerCount': n,
        'startingPlayerId': seats[startIdx].playerId,
      }),
    );
    state = _beginTurn(state, startIdx, ctx, events);
    return GameTransition(state, events);
  }

  // ------------------------------------------------------------ validate

  @override
  CommandRejection? validate(GameState gs, GameCommand cmd) {
    final s = gs as JokerState;
    switch (cmd.type) {
      case 'DRAW_CARD':
        return _validateDraw(s, cmd);
      case 'SHUFFLE_HAND':
        return _validateShuffle(s, cmd);
      case 'ACKNOWLEDGE_RESULT':
        return _validateAck(s, cmd);
      default:
        return CommandRejection('INVALID_COMMAND', 'unknown command ${cmd.type}');
    }
  }

  CommandRejection? _validateDraw(JokerState s, GameCommand cmd) {
    if (s.finished) {
      return const CommandRejection('INVALID_STATE', 'game finished');
    }
    if (s.currentPlayerId != cmd.playerId) {
      return const CommandRejection('NOT_YOUR_TURN', 'not your turn');
    }
    if (cmd.turnId == null) {
      return const CommandRejection('INVALID_COMMAND', 'turnId required');
    }
    if (cmd.turnId != s.turnId) {
      return const CommandRejection('STALE_TURN', 'turn already changed');
    }
    final handle = cmd.data['handle'];
    if (handle is! String || !s.handles.containsKey(handle)) {
      return const CommandRejection('INVALID_COMMAND', 'unknown handle');
    }
    return null;
  }

  CommandRejection? _validateShuffle(JokerState s, GameCommand cmd) {
    if (s.finished) {
      return const CommandRejection('INVALID_STATE', 'game finished');
    }
    final idx = s.indexOfPlayer(cmd.playerId);
    if (idx < 0) {
      return const CommandRejection('INVALID_COMMAND', 'not seated');
    }
    if (s.seats[idx].finished) {
      return const CommandRejection('INVALID_STATE', 'player already finished');
    }
    return null;
  }

  CommandRejection? _validateAck(JokerState s, GameCommand cmd) {
    if (!s.finished) {
      return const CommandRejection('INVALID_STATE', 'game not finished');
    }
    if (s.acks.contains(cmd.playerId)) {
      return const CommandRejection('INVALID_STATE', 'already acknowledged');
    }
    return null;
  }

  // --------------------------------------------------------------- apply

  @override
  GameTransition apply(GameState gs, GameCommand cmd, GameContext ctx) {
    final s = gs as JokerState;
    switch (cmd.type) {
      case 'DRAW_CARD':
        return _draw(s, cmd, ctx);
      case 'SHUFFLE_HAND':
        return _shuffle(s, cmd, ctx);
      case 'ACKNOWLEDGE_RESULT':
        final acks = [...s.acks, cmd.playerId]..sort();
        return GameTransition(s.copyWith(acks: acks), const []);
      default:
        throw StateError('apply called with unvalidated command ${cmd.type}');
    }
  }

  GameTransition _draw(JokerState s, GameCommand cmd, GameContext ctx) {
    final handle = cmd.data['handle'] as String;
    final cardId = s.handles[handle]!;
    final handIndex = s.handleOrder.indexOf(handle);
    final drawerIdx = s.drawerIndex;
    final targetIdx = s.targetIndex;
    final drawer = s.seats[drawerIdx];
    final target = s.seats[targetIdx];
    final card = target.hand.firstWhere((c) => c.cardId == cardId);
    final targetHand = [
      for (final c in target.hand)
        if (c.cardId != cardId) c,
    ];

    final events = <GameEvent>[
      GameEvent(
        type: 'CARD_TRANSFERRED',
        publicData: {
          'turnId': s.turnId,
          'drawerId': drawer.playerId,
          'targetId': target.playerId,
        },
        privateData: {
          drawer.playerId: {'card': card.toJson(), 'handleIndex': handIndex},
          target.playerId: {'removedCardId': cardId},
        },
      ),
    ];

    final seats = [...s.seats];
    final finishOrder = [...s.finishOrder];

    seats[targetIdx] = target.copyWith(hand: targetHand);
    if (targetHand.isEmpty) {
      finishOrder.add(target.playerId);
      seats[targetIdx] = seats[targetIdx].copyWith(finishRank: finishOrder.length);
      events.add(_finishedEvent(target.playerId, finishOrder.length));
    }

    final split = splitPairs(drawer.playerId, [...drawer.hand, card]);
    for (final pair in split.pairs) {
      events.add(GameEvent(type: 'PAIR_REMOVED', publicData: pair.toPublicJson()));
    }
    seats[drawerIdx] = drawer.copyWith(hand: split.remaining);
    if (split.remaining.isEmpty) {
      finishOrder.add(drawer.playerId);
      seats[drawerIdx] = seats[drawerIdx].copyWith(finishRank: finishOrder.length);
      events.add(_finishedEvent(drawer.playerId, finishOrder.length));
    }

    events.add(GameEvent(type: 'TURN_FINISHED', publicData: {'turnId': s.turnId}));

    var next = s.copyWith(
      seats: seats,
      removedPairs: [...s.removedPairs, ...split.pairs],
      finishOrder: finishOrder,
      lastAction: {
        'type': 'DRAW_CARD',
        'drawerId': drawer.playerId,
        'targetId': target.playerId,
      },
    );

    if (seats.where((x) => !x.finished).length <= 1) {
      next = _endGame(next, events);
    } else {
      next = _beginTurn(next, _nextUnfinishedLeft(seats, drawerIdx), ctx, events);
    }
    return GameTransition(next, events, inputLock: jokerInputLock);
  }

  GameTransition _shuffle(JokerState s, GameCommand cmd, GameContext ctx) {
    final idx = s.indexOfPlayer(cmd.playerId);
    final hand = [...s.seats[idx].hand];
    ctx.random.shuffle(hand);
    final seats = [...s.seats];
    seats[idx] = seats[idx].copyWith(hand: hand);

    var next = s.copyWith(
      seats: seats,
      lastAction: {'type': 'SHUFFLE_HAND', 'playerId': cmd.playerId},
    );
    if (s.targetIndex == idx) {
      // Handles follow the target's hand order; regenerate so the drawer
      // cannot track cards across the reshuffle.
      final h = _makeHandles(hand, ctx.random);
      next = next.copyWith(handles: h.handles, handleOrder: h.order);
    }
    final events = <GameEvent>[
      GameEvent(
        type: 'HAND_SHUFFLED',
        publicData: {'playerId': cmd.playerId, 'cardCount': hand.length},
      ),
    ];
    return GameTransition(next, events);
  }

  // ------------------------------------------------------- turn helpers

  JokerState _endGame(JokerState s, List<GameEvent> events) {
    final remaining = [
      for (final seat in s.seats)
        if (!seat.finished) seat.playerId,
    ];
    if (remaining.length != 1) {
      throw StateError('game end with ${remaining.length} unfinished players');
    }
    final loser = remaining.single;
    events.add(GameEvent(
      type: 'GAME_FINISHED',
      publicData: {'ranking': [...s.finishOrder, loser], 'loserId': loser},
    ));
    return s.copyWith(
      loserId: loser,
      drawerIndex: -1,
      targetIndex: -1,
      handles: const {},
      handleOrder: const [],
    );
  }

  JokerState _beginTurn(
    JokerState s,
    int drawerIdx,
    GameContext ctx,
    List<GameEvent> events,
  ) {
    final targetIdx = _nextUnfinishedLeft(s.seats, drawerIdx);
    final h = _makeHandles(s.seats[targetIdx].hand, ctx.random);
    final next = s.copyWith(
      turnNumber: s.turnNumber + 1,
      drawerIndex: drawerIdx,
      targetIndex: targetIdx,
      handles: h.handles,
      handleOrder: h.order,
    );
    events.add(GameEvent(type: 'TURN_STARTED', publicData: {
      'turnId': next.turnId,
      'currentPlayerId': next.currentPlayerId,
      'targetPlayerId': next.targetPlayerId,
    }));
    return next;
  }

  @override
  String? currentTurnId(GameState state) => (state as JokerState).turnId;

  @override
  GameResult? result(GameState gs) {
    final s = gs as JokerState;
    if (!s.finished) return null;
    final loser = s.loserId!;
    return GameResult(
      ranking: [...s.finishOrder, loser],
      losers: [loser],
      summary: {
        'turns': s.turnNumber,
        'removedPairs': s.removedPairs.length,
      },
    );
  }

  @override
  void checkInvariants(GameState state) =>
      checkJokerInvariants(state as JokerState);

  @override
  GameState onPause(GameState state) => state;

  @override
  GameTransition onResume(GameState state, GameContext ctx) =>
      GameTransition(state, const []);

  // --------------------------------------------------------------- views

  @override
  Map<String, dynamic> publicView(GameState gs) {
    final s = gs as JokerState;
    return {
      'gameId': 'joker',
      'turnId': s.turnId,
      'phase': s.finished ? 'FINISHED' : 'PLAYING',
      'currentPlayerId': s.currentPlayerId,
      'targetPlayerId': s.targetPlayerId,
      'players': [for (final seat in s.seats) seat.publicJson()],
      'removedPairs': [for (final p in s.removedPairs) p.toPublicJson()],
      'finishOrder': s.finishOrder,
      'loserId': s.loserId,
      'ranking': result(s)?.ranking,
      'acks': s.acks,
      'rules': s.rules.toJson(),
    };
  }

  @override
  Map<String, dynamic> privateView(GameState gs, String playerId) {
    final s = gs as JokerState;
    final idx = s.indexOfPlayer(playerId);
    final isDrawer = !s.finished && s.currentPlayerId == playerId;
    return {
      'playerId': playerId,
      'hand': idx < 0
          ? <Map<String, dynamic>>[]
          : [for (final c in s.seats[idx].hand) c.faceJson()],
      'isCurrentDrawer': isDrawer,
      'targetHandles': isDrawer ? List<String>.of(s.handleOrder) : <String>[],
    };
  }
}

// ---------------------------------------------------------- file helpers

GameEvent _finishedEvent(String playerId, int finishRank) => GameEvent(
      type: 'PLAYER_FINISHED',
      publicData: {'playerId': playerId, 'finishRank': finishRank},
    );

/// Nearest unfinished seat to the LEFT (next list index, circular) of
/// [from], excluding [from]. Returns -1 if none exists.
int _nextUnfinishedLeft(List<JokerSeat> seats, int from) {
  final n = seats.length;
  for (var k = 1; k <= n; k++) {
    final i = (from + k) % n;
    if (!seats[i].finished) return i;
  }
  return -1;
}

({Map<String, String> handles, List<String> order}) _makeHandles(
  List<JokerCard> hand,
  RandomSource random,
) {
  final used = <String>{};
  final handles = <String, String>{};
  final order = <String>[];
  for (final card in hand) {
    String handle;
    do {
      handle = random.nextToken(8);
    } while (!used.add(handle));
    handles[handle] = card.cardId;
    order.add(handle);
  }
  // Display order must carry no information about hand order or draw history
  // (a drawn card is appended to the drawer's hand, so its slot would reveal
  // when it arrived). Shuffle the handle list on every generation.
  random.shuffle(order);
  return (handles: handles, order: order);
}
