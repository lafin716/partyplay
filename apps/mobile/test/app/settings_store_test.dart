import 'package:flutter_test/flutter_test.dart';
import 'package:platform_core/platform_core.dart';
import 'package:partyplay/app/services/credential_store.dart';
import 'package:partyplay/app/services/settings_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('settings round-trip and defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SettingsStore(await SharedPreferences.getInstance());
    expect(store.load().hasProfile, isFalse);
    expect(store.load().soundOn, isTrue);
    await store.save(const UserSettings(
        nickname: '민지', avatarId: 3, soundOn: false, localeCode: 'en'));
    final s = store.load();
    expect(s.nickname, '민지');
    expect(s.avatarId, 3);
    expect(s.soundOn, isFalse);
    expect(s.localeCode, 'en');
    await store.save(s.copyWith(localeCode: () => null));
    expect(store.load().localeCode, isNull);
  });

  test('clientInstanceId is generated once and reused', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = SettingsStore(prefs).clientInstanceId();
    expect(a, hasLength(32));
    expect(SettingsStore(prefs).clientInstanceId(), a);
  });

  test('credential json round-trip; garbage is rejected', () async {
    const c = RoomCredentials(
      roomId: 'r',
      playerId: 'p',
      reconnectToken: 't',
      clientInstanceId: 'c',
      hosts: ['192.168.0.2'],
      port: 4000,
      secure: true,
      certFingerprint: 'ab',
    );
    final back = decodeCredentials(encodeCredentials(c));
    expect(back?.toJson(), c.toJson());
    expect(decodeCredentials('nope'), isNull);
    expect(decodeCredentials('{"roomId":1}'), isNull);
    expect(decodeCredentials(null), isNull);
    final mem = MemoryCredentialStore();
    await mem.write(c);
    expect((await mem.read())?.playerId, 'p');
    await mem.clear();
    expect(await mem.read(), isNull);
  });
}
