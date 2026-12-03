import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  test('SilentFeedbackService records requests in order', () async {
    final SilentFeedbackService s = SilentFeedbackService();
    await s.play(Sfx.tap);
    await s.play(Sfx.win);
    await s.haptic(Haptic.success);
    expect(s.played, <Sfx>[Sfx.tap, Sfx.win]);
    expect(s.hapticsRequested, <Haptic>[Haptic.success]);
  });

  test('SilentFeedbackService toggles are settable', () {
    final SilentFeedbackService s = SilentFeedbackService(soundEnabled: false);
    expect(s.soundEnabled, isFalse);
    expect(s.hapticsEnabled, isTrue);
    s.hapticsEnabled = false;
    expect(s.hapticsEnabled, isFalse);
  });

  test(
      'AudioFeedbackService skips haptics when disabled and forwards when enabled',
      () async {
    final List<Haptic> sent = <Haptic>[];
    final AudioFeedbackService on = AudioFeedbackService(
      hapticsEnabled: true,
      hapticSink: (Haptic h) async => sent.add(h),
    );
    final AudioFeedbackService off = AudioFeedbackService(
      hapticsEnabled: false,
      hapticSink: (Haptic h) async => sent.add(h),
    );
    await on.haptic(Haptic.medium);
    await off.haptic(Haptic.heavy);
    expect(sent, <Haptic>[Haptic.medium]);
  });

  test('AudioFeedbackService never throws when the loader fails', () async {
    final AudioFeedbackService s = AudioFeedbackService(
      loader: (String key) async => throw StateError('no asset $key'),
    );
    await expectLater(s.play(Sfx.tap), completes);
    await s.dispose();
  });
}
