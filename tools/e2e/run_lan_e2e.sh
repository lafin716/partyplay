#!/usr/bin/env bash
# Real-app LAN end-to-end run (T12): the PartyPlay app on a simulator/emulator
# plays a full Joker game against headless bots over real LAN sockets.
#
#   tools/e2e/run_lan_e2e.sh guest <device-id> [invite-host-override]
#   tools/e2e/run_lan_e2e.sh host  <device-id> [adb]
#
# guest: starts `bot.dart host --players 2`, the app joins by invite.
#        invite-host-override (e.g. 10.0.2.2 for the Android emulator) replaces
#        the h= list in the invite when the device can't reach the Mac's LAN IPs.
# host:  the app opens the room; this script reads `PP_INVITE_OUT:` from the
#        test output and starts `bot.dart join` against it. Pass `adb` for an
#        Android emulator: its room port is `adb forward`ed to the Mac and the
#        bot dials 127.0.0.1 (the emulator's 10.0.2.x is not reachable).
#
# Logs: /tmp/pp_e2e/<role>-<device>.{app,bot}.log. Exit code = flutter test's.
set -uo pipefail
ROLE=${1:?guest|host}; DEV=${2:?device id}; HOST_OVERRIDE=${3:-}
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
OUT=/tmp/pp_e2e; mkdir -p "$OUT"
APP_LOG="$OUT/$ROLE-$DEV.app.log"; BOT_LOG="$OUT/$ROLE-$DEV.bot.log"
BOT_PID=""
cleanup() { [ -n "$BOT_PID" ] && kill "$BOT_PID" 2>/dev/null; }
trap cleanup EXIT

cd "$ROOT"
if [ "$ROLE" = guest ]; then
  dart run tools/bot/bin/bot.dart host --players 2 --game joker \
    > "$BOT_LOG.out" 2> "$BOT_LOG" & BOT_PID=$!
  for _ in $(seq 1 60); do grep -q '^invite:' "$BOT_LOG.out" 2>/dev/null && break; sleep 1; done
  INV=$(grep '^invite:' "$BOT_LOG.out" | head -1 | sed 's/^invite: //')
  [ -n "$INV" ] || { echo "bot host gave no invite"; exit 3; }
  if [ -n "$HOST_OVERRIDE" ]; then
    INV=$(printf '%s' "$INV" | sed -E "s/([?&])h=[^&]*/\1h=$HOST_OVERRIDE/")
  fi
  (cd apps/mobile && flutter test integration_test/lan_play_test.dart -d "$DEV" \
    --dart-define=PP_ROLE=guest --dart-define="PP_INVITE=$INV" \
    --dart-define=PP_NICK=E2E게스트) > "$APP_LOG" 2>&1
  RC=$?
else
  (cd apps/mobile && flutter test integration_test/lan_play_test.dart -d "$DEV" \
    --dart-define=PP_ROLE=host --dart-define=PP_NICK=E2E호스트) > "$APP_LOG" 2>&1 &
  APP_PID=$!
  INV=""
  for _ in $(seq 1 600); do
    INV=$(grep -o 'PP_INVITE_OUT: partyplay://[^ ]*' "$APP_LOG" 2>/dev/null | head -1 | sed 's/^PP_INVITE_OUT: //')
    [ -n "$INV" ] && break
    kill -0 "$APP_PID" 2>/dev/null || break
    sleep 1
  done
  if [ -n "$INV" ] && [ "$HOST_OVERRIDE" = adb ]; then
    PORT=$(printf '%s' "$INV" | sed -E 's/.*[?&]p=([0-9]+).*/\1/')
    adb -s "$DEV" forward "tcp:$PORT" "tcp:$PORT"
    INV=$(printf '%s' "$INV" | sed -E 's/([?&])h=[^&]*/\1h=127.0.0.1/')
  fi
  if [ -n "$INV" ]; then
    dart run tools/bot/bin/bot.dart join --invite "$INV" --name 봇 > "$BOT_LOG" 2>&1 & BOT_PID=$!
  else
    echo "app printed no invite (see $APP_LOG)"
  fi
  wait "$APP_PID"; RC=$?
fi
grep -E 'PP_E2E|All tests passed|Some tests failed' "$APP_LOG" | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-160
echo "flutter test exit=$RC  logs: $APP_LOG $BOT_LOG"
exit $RC
