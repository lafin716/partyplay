import 'dart:math';

import 'package:platform_core/platform_core.dart';
import 'package:protocol/protocol.dart';

/// A command a bot wants to send as a GAME_COMMAND.
class BotMove {
  const BotMove({
    required this.gameId,
    required this.type,
    required this.data,
    required this.turnId,
  });

  final String gameId;
  final String type;
  final Map<String, dynamic> data;
  final String? turnId;

  @override
  String toString() => 'BotMove($type $data turn=$turnId)';
}

/// Chooses a random legal move from what the bot is allowed to see: the public
/// game state plus its own private view. Knows the wire shape of each game
/// (Joker and Countdown); it never reads state the bot is not entitled to.
///
/// Legality is best effort. Races are still possible (the host is
/// authoritative), so the caller must treat NOT_YOUR_TURN / STALE_TURN /
/// INPUT_LOCKED as expected outcomes.
class BotPolicy {
  BotPolicy(this._random);

  final Random _random;

  /// Returns the next move for [playerId], or null when there is nothing to do.
  BotMove? decide({
    required RoomClientState state,
    required String playerId,
  }) {
    final room = state.room;
    final game = room?.game;
    if (room == null || game == null) return null;
    if (room.phase != RoomPhase.inGame) return null;
    if (room.pause != null) return null;
    final pub = game.publicState;
    if (pub['phase'] == 'FINISHED') return null;

    switch (game.gameId) {
      case 'joker':
        return _joker(game, pub, state, playerId);
      case 'countdown':
        return _countdown(game, pub, playerId);
    }
    return null;
  }

  BotMove? _joker(
    GameSessionSummary game,
    Map<String, dynamic> pub,
    RoomClientState state,
    String playerId,
  ) {
    if (pub['currentPlayerId'] != playerId) return null;
    // The private view must belong to the same session; a stale one is ignored.
    if (state.privateSessionId != game.sessionId) return null;
    final priv = state.privateView;
    if (priv == null || priv['isCurrentDrawer'] != true) return null;
    final raw = priv['targetHandles'];
    if (raw is! List || raw.isEmpty) return null;
    final handle = raw[_random.nextInt(raw.length)] as String;
    return BotMove(
      gameId: game.gameId,
      type: 'DRAW_CARD',
      data: {'handle': handle},
      turnId: pub['turnId'] as String?,
    );
  }

  BotMove? _countdown(
    GameSessionSummary game,
    Map<String, dynamic> pub,
    String playerId,
  ) {
    if (pub['currentPlayerId'] != playerId) return null;
    final maxTake = pub['maxTake'] as int? ?? 1;
    return BotMove(
      gameId: game.gameId,
      type: 'TAKE',
      data: {'amount': 1 + _random.nextInt(maxTake)},
      turnId: pub['turnId'] as String?,
    );
  }
}
