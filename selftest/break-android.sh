#!/usr/bin/env bash
# Turn a good test APK into one with a deliberate fault, in seconds rather than a rebuild.
# break-android.sh <good.apk> <no-javascript|wrong-text|blank|crash|late-crash|good> <out.apk>
# "good" goes through the same repacking unharmed: it proves the repacking itself breaks nothing.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/../scripts/lib.sh"
GOOD="$1"; MODE="$2"; OUT="$3"
android_sdk
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cp "$GOOD" "$TMP/in.apk"
if [ "$MODE" = no-javascript ]; then
  zip -qd "$TMP/in.apk" assets/index.android.bundle
else
  mkdir -p "$TMP/assets"
  (cd "$HERE/app" && EXPO_PUBLIC_SELFTEST_MODE="$MODE" npx expo export:embed --platform android --dev false \
    --reset-cache --entry-file index.js --bundle-output "$TMP/assets/index.android.bundle") > "$TMP/log" 2>&1 \
    || { tail -30 "$TMP/log"; fail "could not bundle the '$MODE' app"; }
  (cd "$TMP" && zip -q0 in.apk assets/index.android.bundle)
fi
"$(build_tool zipalign)" -f -P 16 4 "$TMP/in.apk" "$TMP/aligned.apk"
keytool -genkeypair -keystore "$TMP/key" -storepass selftest -keypass selftest -alias k -dname CN=selftest \
  -keyalg RSA -validity 30 > /dev/null 2>&1
"$(build_tool apksigner)" sign --ks "$TMP/key" --ks-pass pass:selftest --out "$OUT" "$TMP/aligned.apk"
say "$OUT has the fault: $MODE"
