#!/usr/bin/env bash
# Is this simulator .app the app we meant to build, and can it run without a dev server?
# check-ios.sh <path to .app> <app id> <build number>
set -euo pipefail
. "$(dirname "$0")/lib.sh"
APP="$1"; ID="$2"; BUILD="$3"
[ -f "$APP/Info.plist" ] || fail "there is no app at $APP"
key() { plutil -extract "$1" raw "$APP/Info.plist" 2> /dev/null || true; }
GOT_ID="$(key CFBundleIdentifier)"; GOT_BUILD="$(key CFBundleVersion)"
[ "$GOT_ID" = "$ID" ] || fail "the app's id is $GOT_ID, expected $ID"
[ "$GOT_BUILD" = "$BUILD" ] || fail "the app's build number is $GOT_BUILD, expected $BUILD (does the app config read IOS_BUILD_NUMBER?)"
[ -s "$APP/main.jsbundle" ] || fail "the app has no JavaScript inside, so it would need a dev server"
say "the app is $ID build $BUILD, with its JavaScript"
