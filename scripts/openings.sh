#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export XDG_DATA_HOME="$tmp"
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi
timeout 300 godot --path flight --resolution 80x180 --disable-vsync --fixed-fps 60 \
  --audio-driver Dummy --script "$PWD/tests/openings.gd" 2>&1 | tee "$tmp/flight.log"
grep -q '^OPENINGS failures=0$' "$tmp/flight.log"
! grep -Eq 'SHADER ERROR|SCRIPT ERROR|^ERROR:' "$tmp/flight.log"
