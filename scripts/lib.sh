# shellcheck shell=bash
# Shared by every script. Must run on macOS's bash 3.2 and BSD tools as well as Linux.
PLATFORM_CACHE="${MTP_CACHE:-$HOME/.cache/mobile-test-platform}"

fail() { echo "WHY THIS JOB FAILED: $*" >&2; exit 1; }
say() { echo "[platform] $*"; }
sha256() { shasum -a 256 "$1" | cut -d' ' -f1; }

# Results for a workflow step, or just the log when run by hand.
output() {
  echo "$1=$2"
  if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "$1=$2" >> "$GITHUB_OUTPUT"; fi
}

# The file under test must be the file that was built.
check_sha() {
  local got; [ -f "$1" ] || fail "there is no file at $1"
  got="$(sha256 "$1")"
  if [ -n "$2" ] && [ "$got" != "$2" ]; then
    fail "$(basename "$1") is not the file that was built: SHA-256 is $got, expected $2"
  fi
}

android_sdk() {
  ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"; export ANDROID_HOME
  [ -d "$ANDROID_HOME" ] || fail "no Android SDK at $ANDROID_HOME (set ANDROID_HOME)"
}
build_tool() {
  local t; t="$(find "$ANDROID_HOME"/build-tools -maxdepth 2 -name "$1" | sort -V | tail -1)"
  [ -n "$t" ] || fail "no $1 in $ANDROID_HOME/build-tools"
  echo "$t"
}
