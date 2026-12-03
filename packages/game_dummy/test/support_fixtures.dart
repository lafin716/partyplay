import 'package:game_core/game_core.dart';

GameContext testContext(int seed) =>
    GameContext(random: SeededRandomSource(seed), nowMs: 0);

List<GamePlayer> players(int n) => [
      for (var i = 0; i < n; i++)
        GamePlayer(playerId: 'p$i', seatIndex: i, nickname: 'P$i'),
    ];
