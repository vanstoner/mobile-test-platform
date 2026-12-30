# shellcheck shell=bash
# Sourced. Runs the app's proof on one named device: its own flow, or a flow made from the text it expects.

export MAESTRO_CLI_NO_ANALYTICS=true MAESTRO_DISABLE_UPDATE_CHECK=true MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true
export MAESTRO_DRIVER_STARTUP_TIMEOUT="${MAESTRO_DRIVER_STARTUP_TIMEOUT:-300000}"

check_proof() { # <expect> <flow>
  if [ -n "$1" ] && [ -n "$2" ]; then fail "give --expect or --flow, not both"; fi
  if [ -z "$1$2" ]; then fail "say what proves the app works: --expect <text> or --flow <file>"; fi
  if [ -n "$2" ] && [ ! -f "$2" ]; then fail "there is no flow file at $2"; fi
}

# One line of <expect> is one text that must appear, as part of any text on the screen.
write_flow() { # <app id> <expect> <file>
  local line escaped
  {
    printf 'appId: %s\n---\n- launchApp\n' "$1"
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      # Escape for a regular expression, then for a single-quoted YAML string.
      escaped="$(printf '%s' "$line" | sed -e 's/[][\.*^$+?(){}|]/\\&/g' -e "s/'/''/g")"
      printf -- "- extendedWaitUntil:\n    visible: '[\\\\s\\\\S]*%s[\\\\s\\\\S]*'\n    timeout: %s000\n" "$escaped" "${MTP_WAIT_SECONDS:-60}"
    done <<< "$2"
  } > "$3"
}

# Maestro's own start-up can fail on a slow machine. That says nothing about the app, so it is
# tried once more. A verdict on the app ([Passed] or [Failed]) is final and never retried.
run_flow() { # <maestro> <device> <app id> <flow> <out>
  local d="$5/maestro" rc try
  mkdir -p "$d"
  for try in 1 2; do
    rc=0
    "$1" --device "$2" test --format junit --output "$5/report.xml" --debug-output "$d" --flatten-debug-output \
      -e "APP_ID=$3" "$4" > "$5/maestro.txt" 2>&1 || rc=$?
    cat "$5/maestro.txt"
    if grep -qE '^\[(Passed|Failed)\]' "$5/maestro.txt"; then return "$rc"; fi
    say "Maestro gave no verdict (attempt $try of 2)"
  done
  fail "the test tool could not run on the device, so the app was not judged (see maestro.txt)"
}
