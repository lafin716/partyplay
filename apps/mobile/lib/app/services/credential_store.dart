import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:platform_core/platform_core.dart';

/// Reconnect credentials of the last room this device joined as a *client*.
///
/// Kept in the platform keystore/keychain and wiped when the room ends or the
/// player leaves. The host never persists credentials: when the host process
/// dies the room is gone (STATE_SYNC.md, no host migration in the MVP).
abstract class CredentialStore {
  Future<RoomCredentials?> read();
  Future<void> write(RoomCredentials c);
  Future<void> clear();
}

/// Encodes credentials; returns null on any malformed input.
RoomCredentials? decodeCredentials(String? raw) {
  if (raw == null) return null;
  try {
    final m = jsonDecode(raw);
    if (m is! Map<String, dynamic>) return null;
    return RoomCredentials.fromJson(m);
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

String encodeCredentials(RoomCredentials c) => jsonEncode(c.toJson());

class SecureCredentialStore implements CredentialStore {
  SecureCredentialStore([FlutterSecureStorage? storage])
      : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;
  static const _key = 'room.reconnect.v1';

  @override
  Future<RoomCredentials?> read() async {
    try {
      return decodeCredentials(await _s.read(key: _key));
    } on Object {
      // Keychain/keystore unavailable or corrupted: behave as "nothing saved".
      return null;
    }
  }

  @override
  Future<void> write(RoomCredentials c) =>
      _s.write(key: _key, value: encodeCredentials(c));

  @override
  Future<void> clear() => _s.delete(key: _key);
}

class MemoryCredentialStore implements CredentialStore {
  RoomCredentials? saved;
  int writes = 0;

  @override
  Future<RoomCredentials?> read() async => saved;
  @override
  Future<void> write(RoomCredentials c) async {
    writes++;
    saved = c;
  }

  @override
  Future<void> clear() async => saved = null;
}
