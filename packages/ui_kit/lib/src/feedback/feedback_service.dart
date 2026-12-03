/// Short UI sound effects. Asset file names are derived in `AudioFeedbackService`.
enum Sfx {
  tap,
  join,
  cardFlip,
  cardDraw,
  cardLost,
  pairRemoved,
  turnStart,
  finished,
  win,
  lose,
  error,
  countdown
}

/// Haptic patterns. Mapped to platform impacts by `AudioFeedbackService`.
enum Haptic { light, medium, heavy, selection, success, warning }

/// Plays sound effects and haptics. Inject it; never use a global singleton.
///
/// Implementations must never throw from [play] or [haptic]: feedback is
/// decorative, so a failing audio route must not break gameplay.
abstract class FeedbackService {
  const FeedbackService();

  /// User setting. When false, [play] is a no-op.
  bool get soundEnabled;
  set soundEnabled(bool value);

  /// User setting. When false, [haptic] is a no-op.
  bool get hapticsEnabled;
  set hapticsEnabled(bool value);

  Future<void> play(Sfx sfx);

  Future<void> haptic(Haptic h);

  /// Releases platform players. Default is a no-op.
  Future<void> dispose() async {}
}

/// Test double. Records every request and plays nothing.
///
/// Also useful for the gallery and for widget tests that must not touch
/// platform channels.
class SilentFeedbackService extends FeedbackService {
  SilentFeedbackService({bool soundEnabled = true, bool hapticsEnabled = true})
      : _sound = soundEnabled,
        _haptics = hapticsEnabled;

  bool _sound;
  bool _haptics;

  /// Every [play] call in order, including ones suppressed by [soundEnabled].
  final List<Sfx> played = <Sfx>[];

  /// Every [haptic] call in order, including ones suppressed by [hapticsEnabled].
  final List<Haptic> hapticsRequested = <Haptic>[];

  @override
  bool get soundEnabled => _sound;

  @override
  set soundEnabled(bool value) => _sound = value;

  @override
  bool get hapticsEnabled => _haptics;

  @override
  set hapticsEnabled(bool value) => _haptics = value;

  @override
  Future<void> play(Sfx sfx) async {
    played.add(sfx);
  }

  @override
  Future<void> haptic(Haptic h) async {
    hapticsRequested.add(h);
  }
}
