#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
report=$(mktemp)
trap 'rm -f -- "$report"' EXIT
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi
timeout 240 godot --path flight --resolution 202x450 --disable-vsync --fixed-fps 60 \
  --audio-driver Dummy --script "$PWD/tests/background.gd" 2>&1 | tee "$report"
grep -qE '^BACKGROUND pairs=96 footprints=18 .* failures=0$' "$report"
! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$report"
