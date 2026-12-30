#!/usr/bin/env bash
# Each group of three RGB frames is a single instant in free flight.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output/frames .tools
temp=$(mktemp -d "$PWD/.tools/compare.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
if [ ! -d flight/.godot/imported ]; then
  godot --headless --path flight --import
fi

capture() {
  godot --path flight --resolution 160x160 --disable-vsync --fixed-fps 30 --audio-driver Dummy \
    --script "$PWD/scripts/comparison.gd" -- "$@" 2>&1 | tee "$temp/capture.log"
  grep -q '^CAPTURE complete' "$temp/capture.log"
  ! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$temp/capture.log"
}

if [ "${1:-all}" != movie ]; then
  capture stills
  (cd output/frames && zip -q -FS ../FractalDescent-Frames.zip ./*.png)
fi
if [ "${1:-all}" = stills ]; then exit 0; fi
capture movie "$temp/flight.rgb"
test "$(stat -c %s "$temp/flight.rgb")" -eq $((640*960*3*3*900))

bold=flight/fonts/SpaceGrotesk-Bold.ttf
title="drawtext=fontfile=$bold:fontsize=32:fontcolor=0xf5fff8:y=20"
world="drawtext=fontfile=$bold:fontsize=25:fontcolor=0xf5fff8:y=1037:x=(w-text_w)/2"
ffmpeg -v error -y -f rawvideo -pixel_format rgb24 -video_size 640x960 -framerate 90 \
  -i "$temp/flight.rgb" -vf "
  tile=3x1:nb_frames=3,pad=1920:1080:0:64:0x06141c,
  drawbox=x=638:y=64:w=4:h=960:c=0x06141c:t=fill,
  drawbox=x=1278:y=64:w=4:h=960:c=0x06141c:t=fill,
  drawbox=x=270:y=60:w=100:h=4:c=0x67f9cb:t=fill,
  drawbox=x=910:y=60:w=100:h=4:c=0xe1a3ff:t=fill,
  drawbox=x=1550:y=60:w=100:h=4:c=0xffcf83:t=fill,
  $title:text='Lumina':x=320-text_w/2,
  $title:text='Iridescence':x=960-text_w/2,
  $title:text='Monolith':x=1600-text_w/2,
  drawtext=fontfile=$bold:fontsize=19:fontcolor=0x9bbbbd:text='F R A C T A L   /   D E S C E N T':x=32:y=1044,
  $world:text='Living Architecture':enable='lt(n,300)',
  $world:text='Organic Abyss':enable='between(n,300,599)',
  $world:text='Geometric Labyrinth':enable='gte(n,600)',
  drawbox=x=1712:y=1049:w=176:h=4:c=0x284952:t=fill,
  drawbox=x=1712:y=1049:w=56:h=4:c=0x67f9cb:t=fill:enable='lt(n,300)',
  drawbox=x=1772:y=1049:w=56:h=4:c=0xff9676:t=fill:enable='between(n,300,599)',
  drawbox=x=1832:y=1049:w=56:h=4:c=0xb991ff:t=fill:enable='gte(n,600)'
  " -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 18 -movflags +faststart \
  output/StyleComparison.mp4
