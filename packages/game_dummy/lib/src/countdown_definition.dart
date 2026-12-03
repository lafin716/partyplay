import 'package:game_core/game_core.dart';

/// Static metadata of the countdown test game ("숫자 피하기").
///
/// Test-only game that proves the module extension path. Thumbnail and i18n
/// keys are placeholders until the UI module defines them.
const GameDefinition countdownDefinition = GameDefinition(
  gameId: 'countdown',
  gameVersion: 1,
  displayName: 'game.countdown.name',
  description: 'game.countdown.description',
  thumbnail: 'assets/games/countdown/thumbnail.png',
  minPlayers: 2,
  maxPlayers: 8,
  estimatedDuration: Duration(minutes: 2),
  category: GameCategory.test,
  supportsReconnect: true,
  settingsSchema: [],
);
