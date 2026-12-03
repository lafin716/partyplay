import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_core/game_core.dart';
import 'package:game_dummy/game_dummy.dart';
import 'package:game_joker/game_joker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import 'services/credential_store.dart';
import 'services/screen_awake.dart';
import 'services/settings_store.dart';

/// Composition root for app-wide dependencies. No globals: everything is a
/// provider and tests override what they need (see `test/app`).

/// Must be overridden in `main()` with the loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('override sharedPreferencesProvider'),
);

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(sharedPreferencesProvider)),
);

final credentialStoreProvider =
    Provider<CredentialStore>((ref) => SecureCredentialStore());

final screenAwakeProvider =
    Provider<ScreenAwake>((ref) => WakelockScreenAwake());

/// Games bundled with the app. Adding a game = one line here (+ its UI).
final gameRegistryProvider = Provider<GameRegistry>(
  (ref) => GameRegistry([JokerGameModule(), CountdownGameModule()]),
);

/// User profile + preferences, persisted on every change.
class SettingsNotifier extends Notifier<UserSettings> {
  @override
  UserSettings build() => ref.watch(settingsStoreProvider).load();

  Future<void> update(UserSettings Function(UserSettings) change) async {
    final next = change(state);
    state = next;
    await ref.read(settingsStoreProvider).save(next);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, UserSettings>(SettingsNotifier.new);

/// Sound + haptics, kept in sync with the user's toggles.
final feedbackServiceProvider = Provider<FeedbackService>((ref) {
  final service = AudioFeedbackService();
  ref.onDispose(service.dispose);
  return service;
});
