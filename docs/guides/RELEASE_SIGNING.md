# Release signing

## Android (Implemented)
- `apps/mobile/android/app/build.gradle` reads `apps/mobile/android/key.properties`
  (gitignored). If the file is absent, release builds fall back to the debug key.
- `key.properties` format:
  ```properties
  storePassword=...
  keyPassword=...
  keyAlias=partyplay
  storeFile=/absolute/path/to/partyplay-release.jks
  ```
- The maintainer's keystore lives outside the repo (`~/.partyplay/`). **Back it up** —
  losing it means users cannot upgrade over existing installs.
- Release cert SHA-256 (from v0.1.1):
  `E6:8C:03:09:80:6E:7F:31:04:8F:33:3B:16:07:66:E6:9B:9D:2F:64:C3:5B:E2:83:BB:4E:74:36:E2:50:E5:BF`
- Build & verify:
  ```bash
  cd apps/mobile && flutter build apk --release
  $ANDROID_HOME/build-tools/<ver>/apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
  ```
- v0.1.0 was signed with the debug key, so v0.1.0 → v0.1.1 requires uninstalling first.

## iOS (free Apple account)
A free Personal Team cannot produce a distributable IPA (7-day profiles, registered
devices only, no TestFlight/App Store). Releases therefore ship an **unsigned IPA**
that each user re-signs with their own Apple ID:
- **Sideloadly** / **AltStore** / **SideStore**: open `partyplay-*-ios-unsigned.ipa`,
  sign in with your Apple ID, install. Re-sign every 7 days.
- Or build from source with Xcode: open `apps/mobile/ios/Runner.xcworkspace`, select your
  Personal Team under Signing & Capabilities, change the bundle id if it is taken, Run.
- CLI equivalent:
  ```bash
  cd apps/mobile && flutter build ios --release --no-codesign
  xcodebuild -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release \
    -destination 'generic/platform=iOS' -allowProvisioningUpdates \
    -allowProvisioningDeviceRegistration DEVELOPMENT_TEAM=<TEAM_ID> CODE_SIGN_STYLE=Automatic build
  ```
- Unsigned IPA packaging: `flutter build ios --release --no-codesign`, then zip
  `Payload/Runner.app` as `*.ipa`.

## Unverified
- Installing the v0.1.1 unsigned IPA via Sideloadly/AltStore on a physical iPhone.
