# shellcheck shell=bash
# Sourced. A simulator that belongs to this run alone, deleted afterwards. Sets UDID.
UDID=""

ios_device_stop() {
  [ -n "$UDID" ] || return 0
  xcrun simctl shutdown "$UDID" > /dev/null 2>&1 || true
  xcrun simctl delete "$UDID" || true
  UDID=""
}

ios_device_start() { # <folder for the start-up log>
  local type="${MTP_IOS_DEVICE:-iPhone 17}" runtime
  [ "$(uname)" = Darwin ] || fail "iOS simulators need a Mac"
  runtime="$(xcrun simctl list runtimes -j | jq -r '[.runtimes[] | select(.isAvailable and .platform == "iOS")]
    | sort_by(.version | split(".") | map(tonumber)) | last | .identifier // empty')"
  [ -n "$runtime" ] || fail "no iOS simulator is installed"
  UDID="$(xcrun simctl create "mtp-$$" "$type" "$runtime")" || fail "could not create a $type on $runtime"
  say "starting $type on ${runtime##*.} as $UDID"
  xcrun simctl bootstatus "$UDID" -b > "$1/boot.txt" 2>&1 || { tail -5 "$1/boot.txt"; fail "the simulator did not start"; }
  say "$UDID is ready"
}
