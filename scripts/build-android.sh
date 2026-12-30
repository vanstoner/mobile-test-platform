#!/usr/bin/env bash
# Build and check a release APK. Run from the app's folder, after npm ci.
# build-android.sh --app-id <id> [--build-number <n>] [--variant <name>] [--abis <list>] [--out <dir>]
# The app config receives APP_VARIANT and ANDROID_VERSION_CODE. Result: <out>/app.apk
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/lib.sh"
ID=""; BUILD=1; VARIANT=""; OUT=mtp-out; ABIS=arm64-v8a,x86_64
while [ $# -gt 0 ]; do case "$1" in
  --app-id) ID="$2" ;; --build-number) BUILD="$2" ;; --variant) VARIANT="$2" ;;
  --abis) ABIS="$2" ;; --out) OUT="$2" ;; *) fail "unknown option $1" ;;
esac; shift 2; done
[ -n "$ID" ] || fail "--app-id is required"
[ -f package.json ] || fail "run this from the app's folder"
android_sdk
export APP_VARIANT="$VARIANT" ANDROID_VERSION_CODE="$BUILD" CI="${CI:-1}"
mkdir -p "$OUT"
npx expo prebuild --platform android --no-install --clean || fail "expo prebuild failed for Android"
# Release, not debug: only a release APK carries its JavaScript. Expo's template signs it
# with a fixed debug key, so one build installs over another.
./android/gradlew -p android assembleRelease --no-daemon "-PreactNativeArchitectures=$ABIS" \
  "-Dorg.gradle.jvmargs=-Xmx${MTP_GRADLE_MEMORY:-4g} -XX:MaxMetaspaceSize=1g" ${MTP_GRADLE_WORKERS:+"--max-workers=$MTP_GRADLE_WORKERS"} || fail "Gradle could not build the APK (first error above)"
cp android/app/build/outputs/apk/release/app-release.apk "$OUT/app.apk"
bash "$HERE/check-android.sh" "$OUT/app.apk" "$ID" "$BUILD"
output sha256 "$(sha256 "$OUT/app.apk")"
