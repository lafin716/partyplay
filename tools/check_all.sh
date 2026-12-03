#!/usr/bin/env bash
# Runs pub get, analyze and tests for every package + the app.
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
fail=0
for d in "$ROOT"/packages/* "$ROOT"/apps/mobile; do
  [ -f "$d/pubspec.yaml" ] || continue
  name=$(basename "$d")
  if grep -q 'sdk: flutter' "$d/pubspec.yaml"; then tool=flutter; else tool=dart; fi
  (cd "$d" && $tool pub get >/dev/null 2>&1) || { echo "FAIL pub get $name"; fail=1; continue; }
  if ! (cd "$d" && $tool analyze >/tmp/pp_analyze_$name.log 2>&1); then echo "FAIL analyze $name (see /tmp/pp_analyze_$name.log)"; fail=1; fi
  if [ -d "$d/test" ] && ls "$d/test" | grep -q '_test.dart'; then
    if ! (cd "$d" && $tool test >/tmp/pp_test_$name.log 2>&1); then echo "FAIL test $name (see /tmp/pp_test_$name.log)"; fail=1; else echo "ok   $name"; fi
  else
    echo "ok   $name (no tests)"
  fi
done
exit $fail
