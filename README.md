# PartyPlay

Offline local-multiplayer party-game platform for Android and iOS (Flutter). One phone hosts a room,
friends join by scanning a QR code on the same Wi-Fi/hotspot, turn order follows where people actually
sit, and cards fly between phones. First game: **Joker (Old Maid / 조커 돌리기)**.

No server, no account, no internet required.

## Repository
See `AGENTS.md` for the package map and rules, `docs/architecture/OVERVIEW.md` for the architecture,
`PROGRESS.md` for live task status.

## Requirements
Flutter 3.27.1 / Dart 3.6.0 (ADR-0002), Xcode for iOS, Android SDK for Android.

## Common commands
```bash
tools/check_all.sh                      # analyze + test every package
cd apps/mobile && flutter run           # run the app
dart run packages/game_joker/bin/simulate.dart --games 10000   # add --seed S, --no-noise
dart run tools/bot/bin/bot.dart --help  # headless bots for e2e/perf
```

## Renaming the brand
App name, tagline and colors: `apps/mobile/lib/app/brand.dart`; native display names:
`apps/mobile/android/app/src/main/AndroidManifest.xml` (`android:label`) and
`apps/mobile/ios/Runner/Info.plist` (`CFBundleDisplayName`). QR URI scheme: `RoomInvite.scheme` in `protocol`.

## Transports

Guests try Google Nearby Connections first (no shared Wi-Fi required) and fall back to LAN WebSocket. Nearby discovery and Android↔iOS interop
are **Implemented in code but Unverified on devices** (ADR-0007). See `docs/architecture/NETWORK.md`.

## Real-device test (NOT executed; BLOCKED, T18)
1. Put 2+ phones on the same Wi-Fi (not a guest network) or the host phone's hotspot.
2. Install a release build (`flutter build apk --release` / Xcode archive) – release uses wss + pinned cert.
3. Follow the matrix in `docs/testing/DEVICE_COMPATIBILITY.md` and record results there.
   Until then every physical-device behaviour stays Unverified. The simulator/emulator run
   (`tools/e2e/run_lan_e2e.sh`) is Implemented but is not a device test.

## Documentation
PRODUCT_SPEC, MVP_SCOPE, architecture/*, protocols/*, game-rules/*, testing/*, SECURITY, ROADMAP,
adr/*, guides/NEW_GAME_GUIDE — all under `docs/`.

## Status
- **Implemented:** see `PROGRESS.md` (DONE rows carry PASS evidence).
- **Planned:** everything in TODO/IN_PROGRESS rows of `PROGRESS.md`.
- **Unverified:** all real-device behaviour (T18 BLOCKED: no physical devices available to the agent).
