import 'game_definition.dart';
import 'game_engine.dart';

/// Holds the game modules bundled with the app. Created and injected by the
/// composition root (no global singleton).
class GameRegistry {
  GameRegistry([Iterable<GameModule> modules = const []]) {
    modules.forEach(register);
  }

  final Map<String, GameModule> _modules = {};

  void register(GameModule module) {
    final id = module.definition.gameId;
    if (_modules.containsKey(id)) {
      throw ArgumentError('game "$id" already registered');
    }
    _modules[id] = module;
  }

  GameModule? byId(String gameId) => _modules[gameId];

  List<GameDefinition> get definitions =>
      _modules.values.map((m) => m.definition).toList(growable: false);

  /// Games that can be played with [playerCount] players.
  List<GameDefinition> playableWith(int playerCount) => definitions
      .where((d) => d.supportsPlayerCount(playerCount))
      .toList(growable: false);
}
