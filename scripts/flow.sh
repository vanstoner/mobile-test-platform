# shellcheck shell=bash
# Sourced. Runs the app's proof on one named device: its own flow, or a flow made from the text it expects.

export MAESTRO_CLI_NO_ANALYTICS=true MAESTRO_DISABLE_UPDATE_CHECK=true MAESTRO_CLI_ANALYSIS_NOTIFICATION_DISABLED=true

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
      printf -- "- extendedWaitUntil:\n    visible: '[\\\\s\\\\S]*%s[\\\\s\\\\S]*'\n    timeout: 60000\n" "$escaped"
    done <<< "$2"
  } > "$3"
}

run_flow() { # <maestro> <device> <app id> <flow> <out>
  local d="$5/maestro"
  mkdir -p "$d"
  "$1" --device "$2" test --format junit --output "$5/report.xml" --debug-output "$d" --flatten-debug-output \
    -e "APP_ID=$3" "$4" 2>&1 | tee "$5/maestro.txt"
  return "${PIPESTATUS[0]}"
}
