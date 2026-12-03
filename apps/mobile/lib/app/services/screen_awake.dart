import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while a room is active. Injected so tests can fake it.
abstract class ScreenAwake {
  Future<void> enable();
  Future<void> disable();
}

class WakelockScreenAwake implements ScreenAwake {
  @override
  Future<void> enable() => WakelockPlus.enable();
  @override
  Future<void> disable() => WakelockPlus.disable();
}

class NoopScreenAwake implements ScreenAwake {
  int enabledCount = 0;
  bool enabled = false;
  @override
  Future<void> enable() async {
    enabled = true;
    enabledCount++;
  }

  @override
  Future<void> disable() async => enabled = false;
}
