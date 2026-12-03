/// Static metadata describing a game module.
enum GameCategory { card, board, party, realtime, test }

enum GameSettingType { boolean, integer, choice }

/// One configurable option of a game (rendered generically by the app).
class GameSettingField {
  const GameSettingField({
    required this.key,
    required this.type,
    required this.defaultValue,
    required this.labelKey,
    this.min,
    this.max,
    this.choices = const [],
  });

  final String key;
  final GameSettingType type;
  final Object defaultValue;

  /// i18n key; the app resolves it (fallback: the key itself).
  final String labelKey;
  final int? min;
  final int? max;
  final List<String> choices;

  /// Validates and normalizes a raw value; returns default when invalid.
  Object normalize(Object? raw) {
    switch (type) {
      case GameSettingType.boolean:
        return raw is bool ? raw : defaultValue;
      case GameSettingType.integer:
        if (raw is! int) return defaultValue;
        if (min != null && raw < min!) return defaultValue;
        if (max != null && raw > max!) return defaultValue;
        return raw;
      case GameSettingType.choice:
        return raw is String && choices.contains(raw) ? raw : defaultValue;
    }
  }
}

class GameDefinition {
  const GameDefinition({
    required this.gameId,
    required this.gameVersion,
    required this.displayName,
    required this.description,
    required this.thumbnail,
    required this.minPlayers,
    required this.maxPlayers,
    required this.estimatedDuration,
    required this.category,
    required this.supportsReconnect,
    this.settingsSchema = const [],
  });

  /// Stable id used on the wire, e.g. 'joker'.
  final String gameId;
  final int gameVersion;

  /// i18n keys (the app resolves them; fallback to raw text).
  final String displayName;
  final String description;

  /// Asset key / path of the thumbnail (resolved by the UI module).
  final String thumbnail;
  final int minPlayers;
  final int maxPlayers;
  final Duration estimatedDuration;
  final GameCategory category;
  final bool supportsReconnect;
  final List<GameSettingField> settingsSchema;

  bool supportsPlayerCount(int n) => n >= minPlayers && n <= maxPlayers;

  Map<String, Object> normalizeSettings(Map<String, Object?> raw) => {
        for (final f in settingsSchema) f.key: f.normalize(raw[f.key]),
      };
}
