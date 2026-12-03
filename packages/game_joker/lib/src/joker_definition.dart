import 'package:game_core/game_core.dart';

/// Static metadata of the Joker (Old Maid) game.
///
/// i18n keys and the thumbnail path are placeholders until the UI module
/// defines them; the app falls back to the raw text.
const GameDefinition jokerDefinition = GameDefinition(
  gameId: 'joker',
  gameVersion: 1,
  displayName: 'game.joker.name',
  description: 'game.joker.description',
  thumbnail: 'assets/games/joker/thumbnail.png',
  minPlayers: 2,
  maxPlayers: 8,
  estimatedDuration: Duration(minutes: 10),
  category: GameCategory.card,
  supportsReconnect: true,
  settingsSchema: [
    GameSettingField(
      key: 'startingPlayer',
      type: GameSettingType.choice,
      defaultValue: 'seat0',
      labelKey: 'game.joker.setting.startingPlayer',
      choices: ['seat0', 'random'],
    ),
  ],
);
