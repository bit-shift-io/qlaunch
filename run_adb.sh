#!/usr/bin/env bash
# Build, install and run the iced Android launcher on a connected device.
# Extra args go to the build script (e.g. ./run_adb.sh debug).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
MODE="${1:-release}"

export JAVA_HOME="${JAVA_HOME:-/opt/jbr-21}"
bash "$ROOT/scripts/build.sh" "$MODE"

case "$MODE" in
  release) APK="$ROOT/build/app/outputs/apk/release/app-release.apk" ;;
  debug)   APK="$ROOT/build/app/outputs/apk/debug/app-debug.apk" ;;
esac

if ! command -v adb >/dev/null 2>&1; then
  echo "adb not found in PATH." >&2
  exit 1
fi

if [ "$MODE" = debug ]; then
  echo "run_adb: installing a DEBUG build: the Rust code is unoptimized and" >&2
  echo "run_adb: stutters on device. Use release (./run_adb.sh) to judge smoothness." >&2
fi
adb install -r "$APK"
adb shell am start -W -n bitshift.qlaunch/.MainActivity