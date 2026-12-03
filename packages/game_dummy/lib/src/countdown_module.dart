import 'package:game_core/game_core.dart';

import 'countdown_definition.dart';
import 'countdown_engine.dart';

/// Registry entry for the countdown test game.
class CountdownGameModule implements GameModule {
  const CountdownGameModule();

  @override
  GameDefinition get definition => countdownDefinition;

  @override
  GameEngine createEngine() => CountdownEngine();
}
