import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// User preferences (non-secret). Persisted with SharedPreferences.
class UserSettings {
  const UserSettings({
    this.nickname = '',
    this.avatarId = 0,
    this.soundOn = true,
    this.hapticsOn = true,
    this.localeCode,
  });

  final String nickname;
  final int avatarId;
  final bool soundOn;
  final bool hapticsOn;

  /// null = follow system (falls back to Korean).
  final String? localeCode;

  bool get hasProfile => nickname.trim().isNotEmpty;

  UserSettings copyWith({
    String? nickname,
    int? avatarId,
    bool? soundOn,
    bool? hapticsOn,
    String? Function()? localeCode,
  }) =>
      UserSettings(
        nickname: nickname ?? this.nickname,
        avatarId: avatarId ?? this.avatarId,
        soundOn: soundOn ?? this.soundOn,
        hapticsOn: hapticsOn ?? this.hapticsOn,
        localeCode: localeCode != null ? localeCode() : this.localeCode,
      );
}

class SettingsStore {
  SettingsStore(this._prefs);
  final SharedPreferences _prefs;

  static const _kNick = 'profile.nickname';
  static const _kAvatar = 'profile.avatar';
  static const _kSound = 'settings.sound';
  static const _kHaptics = 'settings.haptics';
  static const _kLocale = 'settings.locale';
  static const _kInstance = 'device.clientInstanceId';

  /// Random per-install id sent in JOIN_REQUEST so the host can tell a
  /// re-scan of the same QR from a new player. Not a secret, not an identity.
  String clientInstanceId() {
    final existing = _prefs.getString(_kInstance);
    if (existing != null && existing.length >= 16) return existing;
    final rnd = Random.secure();
    final id = List.generate(16, (_) => rnd.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    // Fire-and-forget: the in-memory cache of SharedPreferences is updated
    // synchronously, so later reads in this run already see the id.
    _prefs.setString(_kInstance, id);
    return id;
  }

  UserSettings load() => UserSettings(
        nickname: _prefs.getString(_kNick) ?? '',
        avatarId: _prefs.getInt(_kAvatar) ?? 0,
        soundOn: _prefs.getBool(_kSound) ?? true,
        hapticsOn: _prefs.getBool(_kHaptics) ?? true,
        localeCode: _prefs.getString(_kLocale),
      );

  Future<void> save(UserSettings s) async {
    await _prefs.setString(_kNick, s.nickname);
    await _prefs.setInt(_kAvatar, s.avatarId);
    await _prefs.setBool(_kSound, s.soundOn);
    await _prefs.setBool(_kHaptics, s.hapticsOn);
    if (s.localeCode == null) {
      await _prefs.remove(_kLocale);
    } else {
      await _prefs.setString(_kLocale, s.localeCode!);
    }
  }
}
