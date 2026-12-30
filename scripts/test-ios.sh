#!/usr/bin/env bash
# Prove a built simulator app works, on a simulator made for this run and deleted afterwards.
# test-ios.sh --app <app.zip> --app-id <id> (--expect <text> | --flow <file>) [--sha256 <sum>] [--out <dir>] [--repeat <n>]
#             [--device <udid>]  use this running simulator and leave it running
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/lib.sh"; . "$HERE/flow.sh"; . "$HERE/ios-device.sh"
APP=""; ID=""; EXPECT=""; FLOW=""; SUM=""; OUT=mtp-out/ios; REPEAT=1; DEVICE=""
while [ $# -gt 0 ]; do case "$1" in
  --app) APP="$2" ;; --app-id) ID="$2" ;; --expect) EXPECT="$2" ;; --flow) FLOW="$2" ;;
  --sha256) SUM="$2" ;; --out) OUT="$2" ;; --repeat) REPEAT="$2" ;; --device) DEVICE="$2" ;; *) fail "unknown option $1" ;;
esac; shift 2; done
if [ -z "$APP" ] || [ -z "$ID" ]; then fail "--app and --app-id are required"; fi
check_proof "$EXPECT" "$FLOW"
check_sha "$APP" "$SUM"
[ "$(uname)" = Darwin ] || fail "iOS simulators need a Mac"
MAESTRO="$(bash "$HERE/get-maestro.sh")"
mkdir -p "$OUT"
if [ -z "$FLOW" ]; then FLOW="$OUT/flow.yaml"; write_flow "$ID" "$EXPECT" "$FLOW"; fi

TMP="$(mktemp -d)"
cleanup() {
  [ -n "$DEVICE" ] || ios_device_stop
  rm -rf "$TMP"
}
trap cleanup EXIT
ditto -x -k "$APP" "$TMP/app"
BUNDLE="$(find "$TMP/app" -maxdepth 1 -name '*.app')"
[ -d "$BUNDLE" ] || fail "$APP does not hold one .app"

if [ -n "$DEVICE" ]; then
  UDID="$DEVICE"; xcrun simctl uninstall "$UDID" "$ID" > /dev/null 2>&1 || true
else
  ios_device_start "$OUT"
fi
xcrun simctl install "$UDID" "$BUNDLE" || fail "the app did not install"

# To a file first: under pipefail, grep -q can stop the writer early and make a healthy app look dead.
running() {
  xcrun simctl spawn "$UDID" launchctl list > "$TMP/processes" 2> /dev/null || return 1
  awk -v label="UIKitApplication:${ID}[" 'index($3, label) == 1 && $1 ~ /^[0-9]+$/ { found = 1 } END { exit !found }' "$TMP/processes"
}
judge() { # <flow result>
  xcrun simctl io "$UDID" screenshot "$OUT/screen.png" > /dev/null 2>&1 || true
  xcrun simctl spawn "$UDID" log show --start "$SINCE" --style compact \
    --predicate "process == \"$(basename "$BUNDLE" .app)\"" > "$OUT/device.log" 2>&1 || true
  # On iOS an error at launch can leave the app alive but blank, so the log is asked as well.
  if ! running || grep -q "Unhandled JS Exception" "$OUT/device.log"; then
    [ -s "$BUNDLE/main.jsbundle" ] || fail "the app has no JavaScript inside"
    grep -iE "selftest|RCTFatal|Unhandled JS|Terminating app" "$OUT/device.log" | tail -10 || true
    fail "the app crashed"
  fi
  [ "$1" = 0 ] || fail "the app ran but did not show what was expected (see screen.png and maestro.txt)"
}
for n in $(seq 1 "$REPEAT"); do
  SINCE="$(date "+%Y-%m-%d %H:%M:%S")" # only this run's log counts
  RC=0; run_flow "$MAESTRO" "$UDID" "$ID" "$FLOW" "$OUT" || RC=$?
  sleep 5 # an app can render and then die
  judge "$RC"
  say "run $n of $REPEAT passed"
done
