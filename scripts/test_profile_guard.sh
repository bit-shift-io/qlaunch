#!/usr/bin/env bash
# Checks that scripts/profile.sh refuses to profile a debuggable (unoptimized)
# install, using a fake `adb`. Run: bash scripts/test_profile_guard.sh
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# The fake adb answers get-state and the package dump; any other call fails the
# test, so a refusal must happen before the script measures anything.
cat >"$TMP/adb" <<'EOF'
#!/usr/bin/env bash
args="$*"
case "$args" in
  *get-state*) echo device ;;
  *"dumpsys package bitshift.qlaunch"*) echo "    pkgFlags=[ ${FAKE_FLAGS} HAS_CODE ]" ;;
  *) echo "unexpected adb call: $args" >>"$FAKE_LOG"; exit 9 ;;
esac
EOF
chmod +x "$TMP/adb"

run() {
  FAKE_LOG="$TMP/log" FAKE_FLAGS="$1" PATH="$TMP:$PATH" ALLOW_DEBUG="${2:-}" \
    bash "$ROOT/scripts/profile.sh" >"$TMP/out" 2>&1 && echo 0 || echo $?
}

status=$(run DEBUGGABLE)
[ "$status" = 2 ] || { echo "FAIL: debuggable build exited $status, want 2"; cat "$TMP/out"; exit 1; }
grep -q "debuggable" "$TMP/out" || { echo "FAIL: no explanation printed"; cat "$TMP/out"; exit 1; }
[ ! -e "$TMP/log" ] || { echo "FAIL: measured before refusing"; cat "$TMP/log"; exit 1; }

# A release install passes the guard (the fake then fails the first real call).
status=$(run "ALLOW_BACKUP")
[ "$status" != 2 ] || { echo "FAIL: release build was refused"; cat "$TMP/out"; exit 1; }

# The override lets a deliberate debug profile through the guard.
status=$(run DEBUGGABLE 1)
[ "$status" != 2 ] || { echo "FAIL: ALLOW_DEBUG=1 was refused"; cat "$TMP/out"; exit 1; }

echo "ok: profile.sh debuggable guard"
