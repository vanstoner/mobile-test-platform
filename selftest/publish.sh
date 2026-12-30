#!/usr/bin/env bash
# publish.sh against a stand-in for gh that records what it was asked to do.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP/bin"
cat > "$TMP/bin/gh" <<'G'
#!/usr/bin/env bash
echo "$*" >> "$LOG"
if [ "$2" = view ]; then
  case "$STUB_LIVE" in none) echo "release not found" >&2; exit 1 ;; broken) echo "HTTP 500" >&2; exit 1 ;; *) echo "app-1.0.0-build.$STUB_LIVE.apk" ;; esac
fi
G
chmod +x "$TMP/bin/gh"
export PATH="$TMP/bin:$PATH" LOG="$TMP/log" STUB_LIVE=none
echo apk > "$TMP/a.apk"; SUM="$(shasum -a 256 "$TMP/a.apk" | cut -d' ' -f1)"
run() { : > "$LOG"; bash "$HERE/../scripts/publish.sh" --name app --title App --version 1.0.0 --commit abc --build-number 20 \
  --android "$TMP/a.apk" --android-sha256 "${S-$SUM}" "$@"; }
must() { grep -qF -- "$1" "$LOG" || { cat "$LOG"; echo "WHY THIS JOB FAILED: gh was not asked to: $1"; exit 1; }; }
mustnot() { if grep -qF -- "$1" "$LOG"; then cat "$LOG"; echo "WHY THIS JOB FAILED: gh was asked to: $1"; exit 1; fi; }
refuses() { local why="$1"; shift; : > "$LOG"; if run "$@" > "$TMP/out" 2>&1; then echo "WHY THIS JOB FAILED: published despite: $why"; exit 1; fi
  grep -qF "$why" "$TMP/out" || { cat "$TMP/out"; echo "WHY THIS JOB FAILED: refused for another reason than: $why"; exit 1; }; mustnot "release create"; mustnot "release delete"; }

run --kind beta;            must "release create beta"; must "app-1.0.0-build.20.apk"; must "--prerelease"; mustnot "release delete"
STUB_LIVE=19 run --kind beta;    must "release delete beta"; must "release create beta"
STUB_LIVE=20 run --kind beta;    must "release create beta" # a re-run replaces its own
STUB_LIVE=21 run --kind beta;    mustnot "release delete"; mustnot "release create"
run --kind release;         must "release create v1.0.0-build.20"; must "--latest"; mustnot "release delete"
S=0000 refuses "is not the file that was built" --kind release
S=0000 refuses "is not the file that was built" --kind beta
S="" refuses "no tested SHA-256" --kind release
STUB_LIVE=broken refuses "could not read the current beta" --kind beta
echo "publish: all cases behave"
