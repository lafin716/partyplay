# tools/e2e — real-app LAN end-to-end runs (T12)

`run_lan_e2e.sh` runs the **real PartyPlay app** (real router, `RoomController`,
`LanRoomNetwork` sockets) on a simulator or emulator. The app plays one full
Joker game against a headless bot (`tools/bot`) over a real LAN WebSocket. Only
the camera is replaced: the QR text is typed into the manual invite field.

The test itself is in `apps/mobile/integration_test/lan_play_test.dart`.

```bash
# The app joins a bot host (bot.dart host --players 2 --game joker)
tools/e2e/run_lan_e2e.sh guest <device-id> [invite-host-override]
# The app hosts; the script reads PP_INVITE_OUT from the test output and starts bot.dart join
tools/e2e/run_lan_e2e.sh host  <device-id> [adb]
```

| Device | guest | host |
|---|---|---|
| iOS Simulator | `guest <udid>` (the simulator shares the Mac's network) | `host <udid>` |
| Android emulator | `guest emulator-5554 10.0.2.2` (10.0.2.2 = the Mac, as seen from the emulator) | `host emulator-5554 adb` (`adb forward` the room port, the bot dials 127.0.0.1) |

Logs go to `/tmp/pp_e2e/<role>-<device>.{app,bot}.log`. The exit code is the
exit code of `flutter test`. The `PP_E2E:` lines summarise the run (joined,
seat, draws, ranking).

What a run covers:
- Create or join by invite
- Ready
- Seat registration
- Game selection (host)
- Start
- Drawing cards through the card-back UI until the game ends
- Result

What it does **not** cover:
- Real QR camera scanning
- Two physical phones
- Wi-Fi or hotspot radios
- The iOS local-network permission prompt
- Phone calls, screen lock, background/foreground

These need real devices (T18, `docs/testing/DEVICE_COMPATIBILITY.md`).

Note: the app log in `/tmp/pp_e2e` contains the full test invite, including the
join token, because the runner needs it. These are throwaway test rooms. Do not
reuse this output path for real rooms.
