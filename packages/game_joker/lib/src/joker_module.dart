import 'package:game_core/game_core.dart';

import 'joker_definition.dart';
import 'joker_engine.dart';

/// Registry entry for the Joker game.
class JokerGameModule implements GameModule {
  const JokerGameModule();

  @override
  GameDefinition get definition => jokerDefinition;

  @override
  GameEngine createEngine() => JokerEngine();
}
