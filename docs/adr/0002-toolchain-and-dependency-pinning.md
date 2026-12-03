# ADR-0002: Toolchain pinned to Flutter 3.27.1 / Dart 3.6.0

- Status: Accepted (2026-12-02); still in force as of 2026-12-03. Pinning is a repo-level rule; device toolchain checks are Unverified (T18).

## Context
The development machine has Flutter 3.27.1 (Dart 3.6.0). Upgrading the SDK is out of scope and
would risk breaking the iOS/Android build environment. Many latest package versions require newer Dart.

## Decision
- SDK constraint `^3.6.0` in every package.
- For each dependency choose the newest version that resolves with Dart 3.6 and supports Android+iOS;
  record license and reason in the package README / `docs/architecture/OVERVIEW.md` dependency table.
- Code generation: freezed 3.0.x + json_serializable compatible with analyzer for Dart 3.6.

## Consequences
- Some packages are not at their absolute latest version (documented).
- Upgrading Flutter later = one coordinated change + re-run `tools/check_all.sh` and device tests.

## Amendment (2026-12-02): Android build toolchain
The Flutter 3.27.1 template (AGP 8.1 / Gradle 8.3) could not build with the chosen plugins
(mobile_scanner, flutter_secure_storage, wakelock_plus, audioplayers need newer compileSdk/NDK).
Decided, without changing the Flutter/Dart SDK:

| Item | Value |
|---|---|
| Android Gradle Plugin | 8.7.3 |
| Gradle wrapper | 8.10.2 |
| Kotlin Gradle plugin | 2.1.0 |
| compileSdk | 36 |
| NDK | 27.2.12479018 |
| minSdk | 24 |

Evidence: `flutter build apk --debug` → `✓ Built build/app/outputs/flutter-apk/app-debug.apk`
(Implemented). The only remaining warnings are javac "source/target value 8 is obsolete" notices from plugins.
Release signing and running on real devices: Unverified.
