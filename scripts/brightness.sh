#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .tools
temp=$(mktemp -d "$PWD/.tools/brightness.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
git show concept-04:flight/reef.gdshader >"$temp/reef04.gdshader"
if [ ! -d flight/.godot/imported ]; then godot --headless --path flight --import; fi
XDG_DATA_HOME="$temp" godot --path flight --resolution 162x360 --disable-vsync --fixed-fps 30 \
  --audio-driver Dummy --script "$PWD/tests/brightness.gd" -- "$temp/reef04.gdshader" \
  "$temp/paired.rgb" 2>&1 | tee "$temp/run.log"
! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$temp/run.log"
OPENBLAS_NUM_THREADS=1 python3 tests/brightness.py "$temp/paired.rgb"
