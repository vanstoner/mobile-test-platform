#!/usr/bin/env bash
# Every iOS gate against a good app and each broken one, on a single simulator.
# ios.sh <good app.zip> <app id> <build number>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/../scripts/lib.sh"; . "$HERE/../scripts/ios-device.sh"
GOOD="$1"; ID="$2"; BUILD="$3"; OUT=mtp-out/selftest-ios
S="$HERE/../scripts"
mkdir -p "$OUT"
TMP="$(mktemp -d)"; trap 'ios_device_stop; rm -rf "$TMP"' EXIT
refused() { local why="$1"; shift; bash "$HERE/expect-failure.sh" "$why" bash "$@"; }

bash "$HERE/break-ios.sh" "$GOOD" no-javascript "$TMP/no-javascript.zip"
ditto -x -k "$GOOD" "$TMP/good"; ditto -x -k "$TMP/no-javascript.zip" "$TMP/none"
APP="$(echo "$TMP"/good/*.app)"
bash "$S/check-ios.sh" "$APP" "$ID" "$BUILD"
refused "no JavaScript inside" "$S/check-ios.sh" "$TMP"/none/*.app "$ID" "$BUILD"
refused "expected com.example.other" "$S/check-ios.sh" "$APP" com.example.other "$BUILD"
refused "expected 999999" "$S/check-ios.sh" "$APP" "$ID" 999999
refused "is not the file that was built" "$S/test-ios.sh" --app "$GOOD" --app-id "$ID" --expect x --sha256 0000

ios_device_start "$OUT"
judge() { # <fault> <reason>
  [ -f "$TMP/$1.zip" ] || bash "$HERE/break-ios.sh" "$GOOD" "$1" "$TMP/$1.zip"
  # A broken app never shows the text, so waiting the full minute each time proves nothing more.
  MTP_WAIT_SECONDS=30 refused "$2" "$S/test-ios.sh" --app "$TMP/$1.zip" --app-id "$ID" --expect "self-test (ready)" --device "$UDID" --out "$OUT/$1"
}
# Crashes first: one app's crash must not be blamed on the next.
judge no-javascript "the app has no JavaScript inside"
judge crash "the app crashed"
judge late-crash "the app crashed"
judge wrong-text "did not show what was expected"
judge blank "did not show what was expected"
bash "$HERE/break-ios.sh" "$GOOD" good "$TMP/good.zip"
bash "$S/test-ios.sh" --app "$TMP/good.zip" --app-id "$ID" --flow "$HERE/flow.yaml" --device "$UDID" --out "$OUT/good" --repeat 3
say "iOS: all cases behave"
