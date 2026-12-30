#!/usr/bin/env bash
# Build and check an unsigned app for the iOS simulator. Run from the app's folder, after npm ci, on a Mac.
# build-ios.sh --app-id <id> [--build-number <n>] [--variant <name>] [--out <dir>]
# The app config receives APP_VARIANT and IOS_BUILD_NUMBER. Result: <out>/app.zip holding one .app
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/lib.sh"
ID=""; BUILD=1; VARIANT=""; OUT=mtp-out
while [ $# -gt 0 ]; do case "$1" in
  --app-id) ID="$2" ;; --build-number) BUILD="$2" ;; --variant) VARIANT="$2" ;; --out) OUT="$2" ;;
  *) fail "unknown option $1" ;;
esac; shift 2; done
[ -n "$ID" ] || fail "--app-id is required"
[ "$(uname)" = Darwin ] || fail "iOS builds need a Mac"
[ -f package.json ] || fail "run this from the app's folder"
export APP_VARIANT="$VARIANT" IOS_BUILD_NUMBER="$BUILD" CI="${CI:-1}" LANG="${LANG:-en_US.UTF-8}"
mkdir -p "$OUT"
npx expo prebuild --platform ios --no-install --clean || fail "expo prebuild failed for iOS"
(cd ios && pod install) || fail "pod install failed"
# The project is named after the app, so find it rather than guess.
WORKSPACE="$(find ios -maxdepth 1 -name '*.xcworkspace')"
[ "$(echo "$WORKSPACE" | grep -c .)" = 1 ] || fail "expected one Xcode workspace in ios/, found: $WORKSPACE"
SCHEME="$(basename "$WORKSPACE" .xcworkspace)"
# Release, so the JavaScript is inside. arm64 only: GitHub's Macs and Rob's are Apple silicon.
if ! xcodebuild -workspace "$WORKSPACE" -scheme "$SCHEME" -configuration Release -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath ios/build ARCHS=arm64 CODE_SIGNING_ALLOWED=NO \
  COMPILER_INDEX_STORE_ENABLE=NO build > "$OUT/xcodebuild.log" 2>&1; then
  tail -40 "$OUT/xcodebuild.log"; grep -E 'error:' "$OUT/xcodebuild.log" | head -20 || true
  fail "Xcode could not build the app (errors above, full log in $OUT/xcodebuild.log)"
fi
APP="ios/build/Build/Products/Release-iphonesimulator/$SCHEME.app"
bash "$HERE/check-ios.sh" "$APP" "$ID" "$BUILD"
# ditto keeps the links and attributes that zip loses.
ditto -c -k --sequesterRsrc --keepParent "$APP" "$OUT/app.zip"
output sha256 "$(sha256 "$OUT/app.zip")"
