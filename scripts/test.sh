#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export XDG_DATA_HOME="$test_dir"
export XDG_CONFIG_HOME="$test_dir"
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi
timeout 90 godot --headless --path flight --script "$PWD/tests/flight.gd" 2>&1 | tee "$test_dir/result"
grep -q 'RESULT errors=0' "$test_dir/result"
! grep -qE 'SCRIPT ERROR|^ERROR:' "$test_dir/result"
