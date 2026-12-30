#!/usr/bin/env bash
# Passes only if the command fails AND gives the expected reason.
# expect-failure.sh <reason> <command...>
set -uo pipefail
WANT="$1"; shift
LOG="$(mktemp)"; trap 'rm -f "$LOG"' EXIT
"$@" 2>&1 | tee "$LOG" | sed 's/^WHY THIS JOB FAILED/(expected) failure reason/'
RC="${PIPESTATUS[0]}"
if [ "$RC" = 0 ]; then echo "WHY THIS JOB FAILED: the gate passed something broken; expected: $WANT"; exit 1; fi
if ! grep '^WHY THIS JOB FAILED' "$LOG" | grep -qF -- "$WANT"; then
  echo "WHY THIS JOB FAILED: the gate failed for the wrong reason; expected: $WANT"; exit 1
fi
echo "ok: refused, because: $WANT"
