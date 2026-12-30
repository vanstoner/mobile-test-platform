#!/usr/bin/env bash
# Print the path of the pinned Maestro, downloading and checking it the first time.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
VERSION=2.14.0
SHA=8ec4d45b57d8fe1cabac5063fba93fe8badd1b0768a01918be2c192b28b96500
DIR="$PLATFORM_CACHE/maestro-$VERSION"
if [ ! -x "$DIR/maestro/bin/maestro" ]; then
  mkdir -p "$PLATFORM_CACHE"
  TMP="$(mktemp -d "$PLATFORM_CACHE/download.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
  curl -fsSL --retry 3 -o "$TMP/maestro.zip" \
    "https://github.com/mobile-dev-inc/maestro/releases/download/cli-$VERSION/maestro.zip" || fail "could not download Maestro $VERSION"
  [ "$(sha256 "$TMP/maestro.zip")" = "$SHA" ] || fail "Maestro $VERSION does not match its pinned SHA-256"
  unzip -q "$TMP/maestro.zip" -d "$TMP"
  mkdir -p "$DIR"; mv "$TMP/maestro" "$DIR/"
fi
echo "$DIR/maestro/bin/maestro"
