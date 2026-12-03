/// Who draws first.
enum JokerStartingPlayer { seat0, random }

/// Rule configuration of one Joker game.
///
/// v1 implements only [startingPlayer]. Automatic pair removal (always on),
/// one joker (fixed) and leftward turn direction (fixed) are not configurable
/// yet; see docs/game-rules/JOKER_RULES.md, section "Planned".
class JokerRules {
  const JokerRules({this.startingPlayer = JokerStartingPlayer.seat0});

  final JokerStartingPlayer startingPlayer;

  /// Reads the normalized settings map produced by
  /// `jokerDefinition.normalizeSettings`.
  factory JokerRules.fromSettings(Map<String, Object> settings) {
    return JokerRules(
      startingPlayer: settings['startingPlayer'] == 'random'
          ? JokerStartingPlayer.random
          : JokerStartingPlayer.seat0,
    );
  }

  Map<String, dynamic> toJson() => {'startingPlayer': startingPlayer.name};
}
