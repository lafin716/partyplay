# Device Compatibility

Build environment: macOS, Flutter 3.27.1. Available: iOS Simulator (iPhone 15 / 15 Pro / SE 3rd gen),
Android emulator `Pixel_2_API_36`. **No physical phones are connected**, so every item that needs real
radios, two physical devices, phone calls or local-network permission prompts is **Unverified**.

## Implemented on simulator/emulator only: app ↔ bot over sockets (T12, 2026-12-02)

`tools/e2e/run_lan_e2e.sh` runs the real app (manual invite entry replaces the camera) against a headless
`tools/bot` peer on the Mac, then plays one full Joker game to the result.

| Run | Result | Evidence |
|---|---|---|
| iOS Simulator (iPhone 15 Pro, iOS) app = guest, Mac bot = host | PASS | joined, seat 1, 6 draws, ranked, bot host snapshot match 1/1 |
| iOS Simulator app = host, Mac bot = guest | PASS | `host` test exit 0, seat 1, 4 draws, result screen reached |
| Android emulator Pixel_2_API_36 app = guest (invite host 10.0.2.2) | PASS | exit 0, seat 1, 9 draws, ranked |
| Android emulator app = host (`adb forward`) | PASS | exit 0, seat 1, 12 draws, result screen reached |

These runs use the emulator's NAT or the simulator's shared network stack, not Wi-Fi between phones.
They prove that the app's room, seat, game and result flow works over real sockets. They do not prove
the cross-device rows below.


Real-device status: **BLOCKED (T18)**. Every row below is Unverified until it is run on physical hardware.

| Scenario | Status | Evidence |
|---|---|---|
| Android host → Android client | Unverified | — |
| Android host → iOS client | Unverified | — |
| iOS host → Android client | Unverified | — |
| iOS host → iOS client | Unverified | — |
| Mixed 8 players | Unverified (bots over real sockets: see T11) | — |
| Router without internet | Unverified | — |
| Phone hotspot | Unverified | — |
| Incoming call | Unverified | — |
| Screen lock | Unverified | — |
| Background/foreground | Unverified (lifecycle hooks unit-tested only) | — |
| Local network permission denied (iOS) | Unverified | — |
| Nearby: Android host → Android client (P2P_STAR, auto-accept) | Unverified | — |
| Nearby: Android host → iOS client (`.star`) | Unverified (interop is the open question, ADR-0007) | — |
| Nearby: iOS host → Android client | Unverified | — |
| Nearby: iOS host → iOS client | Unverified | — |
| Nearby: Bluetooth off at host start or client join, then fallback to LAN | Unverified | — |
| Nearby: Bluetooth/Location/Nearby permission denied (Android) or Bluetooth denied (iOS) | Unverified | — |
| Nearby: host without Wi-Fi (Nearby-only room) | Unverified | — |
| Nearby: client falls back to LAN after the 12 s Nearby timeout | Unverified | — |
| App restart → resume credentials | Unverified (resume flow covered by platform_core/bot reconnect tests) | — |
| TLS pinning (wss, release build) on iOS and Android | Unverified (SEC1 EC key handling, ATS/cleartext config; ADR-0004) | — |
| Secure storage of reconnect credentials on iOS Keychain / Android Keystore | Unverified | — |
| Camera QR scan and manual invite paste | Unverified (manual paste only tested on simulator/emulator) | — |
| 60 FPS / frame time during card animations | Unverified (no device measurement; perf numbers are host loopback only) | — |
| Heartbeat and grace tuning (3 s / 10 s / 60 s) on real Wi-Fi | Unverified (initial values) | — |

How to run the matrix: see "Real-device test" in README.
