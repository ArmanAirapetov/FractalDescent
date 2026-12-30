#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output .tools
godot --path flight --resolution 540x1200 --disable-vsync --fixed-fps 30 \
 --write-movie "$PWD/.tools/preview.avi" --script "$PWD/scripts/preview.gd" --quit-after 905
ffmpeg -loglevel error -y -i .tools/preview.avi -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 17 -movflags +faststart output/FreeFlight.mp4
rm .tools/preview.avi
