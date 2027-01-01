#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XDG_DATA_HOME="$tmp"
if [ "$#" -eq 0 ]; then
  git show v0.5.2:flight/reef.gdshader > "$tmp/old.gdshader"
else
  cp "$1" "$tmp/old.gdshader"
fi
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi
timeout 420 godot --path flight --resolution 80x180 --disable-vsync --fixed-fps 60 \
  --audio-driver Dummy --script "$PWD/tests/visibility.gd" -- "$tmp/old.gdshader" "$tmp/rays.rgb" 2>&1 | tee "$tmp/run.log"
! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$tmp/run.log"
python3 tests/visibility.py "$tmp/rays.rgb"
