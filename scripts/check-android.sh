#!/usr/bin/env bash
# Is this APK the app we meant to build, and can it run without a dev server?
# check-android.sh <apk> <app id> <build number>
set -euo pipefail
. "$(dirname "$0")/lib.sh"
APK="$1"; ID="$2"; BUILD="$3"
android_sdk
check_sha "$APK" ""
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
"$(build_tool aapt2)" dump badging "$APK" > "$TMP/badging" || fail "$APK is not a readable APK"
LINE="$(sed -n '/^package:/p' "$TMP/badging")"; echo "$LINE"
GOT_ID="$(echo "$LINE" | sed -E "s/.* name='([^']*)'.*/\1/")"
GOT_BUILD="$(echo "$LINE" | sed -E "s/.* versionCode='([^']*)'.*/\1/")"
[ "$GOT_ID" = "$ID" ] || fail "the APK's id is $GOT_ID, expected $ID"
[ "$GOT_BUILD" = "$BUILD" ] || fail "the APK's build number is $GOT_BUILD, expected $BUILD (does the app config read ANDROID_VERSION_CODE?)"
unzip -l "$APK" > "$TMP/files"
grep -q 'assets/index.android.bundle' "$TMP/files" || fail "the APK has no JavaScript inside, so it would need a dev server"
say "the APK is $ID build $BUILD, with its JavaScript"
