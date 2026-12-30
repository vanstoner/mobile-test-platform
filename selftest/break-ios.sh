#!/usr/bin/env bash
# Turn a good simulator app into one with a deliberate fault. "good" repacks it unharmed.
# break-ios.sh <good.zip> <no-javascript|wrong-text|blank|crash|late-crash|good> <out.zip>
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/../scripts/lib.sh"
GOOD="$1"; MODE="$2"; OUT="$3"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
ditto -x -k "$GOOD" "$TMP/app"
APP="$(find "$TMP/app" -maxdepth 1 -name '*.app')"
rm "$APP/main.jsbundle"
if [ "$MODE" != no-javascript ]; then
  (cd "$HERE/app" && EXPO_PUBLIC_SELFTEST_MODE="$MODE" npx expo export:embed --platform ios --dev false \
    --reset-cache --entry-file index.js --bundle-output "$APP/main.jsbundle") > "$TMP/log" 2>&1 \
    || { tail -30 "$TMP/log"; fail "could not bundle the '$MODE' app"; }
fi
ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT"
say "$OUT has the fault: $MODE"
