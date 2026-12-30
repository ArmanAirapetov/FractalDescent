#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
report=$(mktemp)
trap 'rm -f -- "$report"' EXIT
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi
timeout 240 godot --path flight --disable-vsync --fixed-fps 60 --audio-driver Dummy \
  --script "$PWD/tests/continuity.gd" --quit-after 810 2>&1 | tee "$report"
grep -qE '^SUMMARY pairs=126 reverse=27 edges=36 .* failures=0$' "$report"
! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$report"
