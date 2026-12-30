#!/usr/bin/env bash
# Prove a built APK works, on a virtual phone made for this run.
# test-android.sh --app <apk> --app-id <id> (--expect <text> | --flow <file>) [--sha256 <sum>] [--out <dir>] [--repeat <n>]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/lib.sh"; . "$HERE/flow.sh"; . "$HERE/android-device.sh"
APP=""; ID=""; EXPECT=""; FLOW=""; SUM=""; OUT=mtp-out/android; REPEAT=1
while [ $# -gt 0 ]; do case "$1" in
  --app) APP="$2" ;; --app-id) ID="$2" ;; --expect) EXPECT="$2" ;; --flow) FLOW="$2" ;;
  --sha256) SUM="$2" ;; --out) OUT="$2" ;; --repeat) REPEAT="$2" ;; *) fail "unknown option $1" ;;
esac; shift 2; done
if [ -z "$APP" ] || [ -z "$ID" ]; then fail "--app and --app-id are required"; fi
check_proof "$EXPECT" "$FLOW"
check_sha "$APP" "$SUM"
android_sdk
MAESTRO="$(bash "$HERE/get-maestro.sh")"
mkdir -p "$OUT"
if [ -z "$FLOW" ]; then FLOW="$OUT/flow.yaml"; write_flow "$ID" "$EXPECT" "$FLOW"; fi

trap android_device_stop EXIT
android_device_start
A() { adb -s "$SERIAL" "$@"; }
evidence() {
  A exec-out screencap -p > "$OUT/screen.png" 2> /dev/null || true
  A logcat -d > "$OUT/device.log" 2> /dev/null || true
}
# The most useful reason first: a crash also means the text is missing.
judge() { # <flow result>
  evidence
  if grep -q "Unable to load script" "$OUT/device.log"; then fail "the app has no JavaScript inside"; fi
  if grep -qE "Process: $ID(,|\$)|>>> $ID <<<|ANR in $ID" "$OUT/device.log" || [ -z "$(A shell pidof "$ID" || true)" ]; then
    grep -E "AndroidRuntime|ReactNativeJS" "$OUT/device.log" | tail -15 || true
    fail "the app crashed"
  fi
  [ "$1" = 0 ] || fail "the app ran but did not show what was expected (see screen.png and maestro.txt)"
}

A install -r "$APP" || fail "the APK did not install"
for n in $(seq 1 "$REPEAT"); do
  A logcat -c || true
  RC=0; run_flow "$MAESTRO" "$SERIAL" "$ID" "$FLOW" "$OUT" || RC=$?
  sleep 5 # an app can render and then die
  judge "$RC"
  say "run $n of $REPEAT passed"
done
