#!/usr/bin/env bash
# Reuse a deterministic Godot mixer pass. Preserve the game balance in the video.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output .tools
temp=$(mktemp -d "$PWD/.tools/comfort.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
export XDG_DATA_HOME="$temp"
capture() {
  local mode=$1 name="$1${2:-}" driver=(--audio-driver Dummy)
  if [ "$mode" = mix ]; then driver=(--write-movie "$temp/mix.avi"); fi
  godot --path flight --resolution 160x160 --disable-vsync --fixed-fps 30 "${driver[@]}" \
    --script "$PWD/scripts/comfort.gd" -- "$mode" "$temp/$name.rgb" "${2:-}" 2>&1 | tee "$temp/$name.log"
  grep -q '^CAPTURE complete' "$temp/$name.log"
  ! grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$temp/$name.log"
}
if [ ! -d flight/.godot/imported ]; then godot --headless --path flight --import; fi
codec=(-c:v libx264 -crf 18 -preset veryfast -pix_fmt yuv420p -movflags +faststart)
raw=(-f rawvideo -pixel_format rgb24)
if [ "${1:-all}" != effects ]; then
  capture mix
  capture demo
  test "$(stat -c %s "$temp/demo.rgb")" -eq $((540*1206*3*1350))
  ffmpeg -v error -y "${raw[@]}" -video_size 540x1206 -framerate 30 -i "$temp/demo.rgb" \
    -i "$temp/mix.avi" -map 0:v -map 1:a -t 45 -af 'volume=5dB,afade=t=out:st=43:d=2' \
    -c:a aac -b:a 192k "${codec[@]}" output/Descent05.mp4
fi
if [ "${1:-all}" = demo ]; then exit 0; fi
for world in 0 1 2; do
  capture effects "$world"
  test "$(stat -c %s "$temp/effects$world.rgb")" -eq $((432*720*3*900))
done
font=flight/fonts/SpaceGrotesk-Bold.ttf
title="drawtext=fontfile=$font:fontsize=28:fontcolor=0xf5fff8:y=15"
world="drawtext=fontfile=$font:fontsize=21:fontcolor=0xe2f8f0:y=793:x=(w-text_w)/2"
ffmpeg -v error -y "${raw[@]}" -video_size 432x720 -framerate 90 -i "concat:$temp/effects0.rgb|$temp/effects1.rgb|$temp/effects2.rgb" \
  -vf "tile=3x1:nb_frames=3,pad=1296:832:0:56:0x06141c,
  drawbox=x=430:y=56:w=4:h=720:c=0x06141c:t=fill,
  drawbox=x=862:y=56:w=4:h=720:c=0x06141c:t=fill,
  $title:text='Calm':x=216-text_w/2,
  $title:text='Soft':x=648-text_w/2,
  $title:text='Living':x=1080-text_w/2,
  drawbox=x=594:y=52:w=108:h=4:c=0x9affdf:t=fill,
  $world:text='Living Architecture    /    Lumina':enable='lt(n,300)',
  $world:text='Organic Abyss    /    Iridescence':enable='between(n,300,599)',
  $world:text='Geometric Labyrinth    /    Monolith':enable='gte(n,600)'" \
  -an "${codec[@]}" output/LightingComparison.mp4
