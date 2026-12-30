#!/usr/bin/env bash
# A verdict on the app is final; only a tool that gave none is tried again.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"; . "$HERE/../scripts/lib.sh"; . "$HERE/../scripts/flow.sh"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cat > "$TMP/maestro" <<'M'
#!/usr/bin/env bash
echo x >> "$TRIES"; n="$(grep -c x "$TRIES")"
case "$(echo "$PLAN" | cut -d, -f"$n")" in
  pass) echo "[Passed] flow (1s)" ;; fail) echo "[Failed] flow (1s)"; exit 1 ;; *) echo "driver not ready in time"; exit 1 ;;
esac
M
chmod +x "$TMP/maestro"
check() { # <plan> <expected result> <expected tries>
  local rc=0; rm -f "$TMP/tries"
  (export PLAN="$1" TRIES="$TMP/tries"; run_flow "$TMP/maestro" dev a.b flow.yaml "$TMP/out") > "$TMP/log" 2>&1 || rc=$?
  if [ "$rc" != "$2" ] || [ "$(grep -c x "$TMP/tries")" != "$3" ]; then cat "$TMP/log"; fail "plan '$1' gave $rc after $(grep -c x "$TMP/tries") tries"; fi
}
check pass 0 1
check fail 1 1
check broken,pass 0 2
check broken,fail 1 2
check broken,broken 1 2
grep -q "the test tool could not run" "$TMP/log" || fail "a tool failure was not named as one"
echo "flow: all cases behave"
