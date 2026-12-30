#!/usr/bin/env bash
# The whole route on a Mac: build the app in this folder and prove it on virtual devices.
# local.sh --app-id <id> (--expect <text> | --flow <file>) [--variant <name>] [--platform android|ios|both] [--test-command <cmd>] [--out <dir>]
# One platform after the other, to spare the machine. Publishes nothing.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/lib.sh"
ID=""; EXPECT=""; FLOW=""; VARIANT=""; PLATFORM=both; TESTS=""; OUT=mtp-out
while [ $# -gt 0 ]; do case "$1" in
  --app-id) ID="$2" ;; --expect) EXPECT="$2" ;; --flow) FLOW="$2" ;; --variant) VARIANT="$2" ;;
  --platform) PLATFORM="$2" ;; --test-command) TESTS="$2" ;; --out) OUT="$2" ;; *) fail "unknown option $1" ;;
esac; shift 2; done
[ -n "$ID" ] || fail "--app-id is required"
case "$PLATFORM" in android | ios | both) ;; *) fail "--platform must be android, ios or both" ;; esac
# Someone is using this Mac: run at low priority, with a smaller, narrower Gradle.
renice -n 15 -p $$ > /dev/null
export MTP_GRADLE_MEMORY="${MTP_GRADLE_MEMORY:-3g}" MTP_GRADLE_WORKERS="${MTP_GRADLE_WORKERS:-4}"
FREE_GB="$(df -g . | awk 'NR==2 {print $4}')"
[ "$FREE_GB" -ge 8 ] || fail "only $FREE_GB GB of disk is free; a build needs about 8"
if [ -n "$TESTS" ]; then bash -euo pipefail -c "$TESTS" || fail "the app's own tests failed"; fi
if [ "$PLATFORM" != ios ]; then
  # This Mac's own processor only: half the native code to compile.
  bash "$HERE/build-android.sh" --app-id "$ID" --variant "$VARIANT" --abis arm64-v8a --out "$OUT"
  bash "$HERE/test-android.sh" --app "$OUT/app.apk" --app-id "$ID" --sha256 "$(sha256 "$OUT/app.apk")" \
    --expect "$EXPECT" --flow "$FLOW" --out "$OUT/android"
fi
if [ "$PLATFORM" != android ]; then
  bash "$HERE/build-ios.sh" --app-id "$ID" --variant "$VARIANT" --out "$OUT"
  bash "$HERE/test-ios.sh" --app "$OUT/app.zip" --app-id "$ID" --sha256 "$(sha256 "$OUT/app.zip")" \
    --expect "$EXPECT" --flow "$FLOW" --out "$OUT/ios"
fi
say "all passed; screenshots, logs and reports are in $OUT"
