#!/usr/bin/env bash
# Publish the tested files as a GitHub release.
# publish.sh --kind beta|release --name <file prefix> --title <app name> --version <x.y.z> --build-number <n> --commit <sha>
#            [--tag <beta tag>] [--notes <text>] [--android <apk> --android-sha256 <sum>] [--ios <zip> --ios-sha256 <sum>]
# beta:    one rolling pre-release, replaced by newer builds only.
# release: v<version>-build.<n>, marked Latest.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
KIND=""; NAME=""; TITLE=""; VERSION=""; BUILD=""; COMMIT=""; TAG=beta; NOTES=""
APK=""; APK_SUM=""; IOS=""; IOS_SUM=""
while [ $# -gt 0 ]; do case "$1" in
  --kind) KIND="$2" ;; --name) NAME="$2" ;; --title) TITLE="$2" ;; --version) VERSION="$2" ;;
  --build-number) BUILD="$2" ;; --commit) COMMIT="$2" ;; --tag) TAG="$2" ;; --notes) NOTES="$2" ;;
  --android) APK="$2" ;; --android-sha256) APK_SUM="$2" ;; --ios) IOS="$2" ;; --ios-sha256) IOS_SUM="$2" ;;
  *) fail "unknown option $1" ;;
esac; shift 2; done
for v in "$KIND" "$NAME" "$TITLE" "$VERSION" "$COMMIT"; do [ -n "$v" ] || fail "--kind, --name, --title, --version and --commit are required"; done
echo "$BUILD" | grep -qE '^[1-9][0-9]*$' || fail "--build-number must be a positive whole number"
[ -n "$APK$IOS" ] || fail "there is nothing to publish"

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
BASE="$NAME-$VERSION-build.$BUILD"
add() { # <file> <tested sum> <published name>
  [ -n "$2" ] || fail "no tested SHA-256 was given for $1"
  check_sha "$1" "$2"
  cp "$1" "$TMP/$3"; FILES+=("$TMP/$3")
  printf -- '- `%s`\n  SHA-256 `%s`\n' "$3" "$2" >> "$TMP/notes"
}
FILES=(); printf '%s\n\nTested on a virtual device before publishing:\n\n' "$NOTES" > "$TMP/notes"
if [ -n "$APK" ]; then add "$APK" "$APK_SUM" "$BASE.apk"; fi
if [ -n "$IOS" ]; then add "$IOS" "$IOS_SUM" "$BASE-ios-simulator.zip"; fi

case "$KIND" in
  release)
    gh release create "v$VERSION-build.$BUILD" "${FILES[@]}" --target "$COMMIT" --latest \
      --title "$TITLE $VERSION (build $BUILD)" --notes-file "$TMP/notes" || fail "GitHub refused the release" ;;
  beta)
    # Stacked pull requests finish in any order: an older run never replaces a newer beta.
    LIVE=""
    if gh release view "$TAG" --json assets --jq '.assets[].name' > "$TMP/live" 2> "$TMP/err"; then
      LIVE="$(sed -nE 's/.*-build\.([0-9]+)(\.apk|-ios-simulator\.zip)$/\1/p' "$TMP/live" | sort -n | tail -1)"
    elif ! grep -qi 'not found' "$TMP/err"; then
      cat "$TMP/err"; fail "could not read the current $TAG release"
    fi
    if [ -n "$LIVE" ] && [ "$LIVE" -gt "$BUILD" ]; then say "$TAG already holds newer build $LIVE; nothing published"; exit 0; fi
    if [ -s "$TMP/live" ]; then gh release delete "$TAG" --cleanup-tag --yes || fail "could not replace the old $TAG release"; fi
    gh release create "$TAG" "${FILES[@]}" --target "$COMMIT" --prerelease --latest=false \
      --title "$TITLE Beta (build $BUILD)" --notes-file "$TMP/notes" || fail "GitHub refused the $TAG release" ;;
  *) fail "--kind must be beta or release" ;;
esac
say "published $BASE"
