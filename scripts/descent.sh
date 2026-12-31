#!/usr/bin/env bash
# Reproduce the 0.3 / 0.4 split screen and the portrait flight with telemetry.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output .tools
temp=$(mktemp -d "$PWD/.tools/descent.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT

capture_flight() {
  local project=$1 mode=$2 destination=$3 height=$4 count=$5
  if [ ! -d "$project/.godot/imported" ]; then
    godot --headless --path "$project" --import
  fi
  godot --path "$project" --resolution 160x160 --disable-vsync --fixed-fps 30 \
    --audio-driver Dummy --script "$PWD/scripts/comparison.gd" -- "$mode" "$destination" \
    2>&1 | tee "$temp/capture.log"
  grep -q '^CAPTURE complete' "$temp/capture.log"
  if grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$temp/capture.log"; then exit 1; fi
  test "$(stat -c %s "$destination")" -eq $((540*height*3*count))
}

encode_comparison() {
  local font=flight/fonts/SpaceGrotesk-Bold.ttf
  local title="drawtext=fontfile=$font:fontsize=30:y=21"
  local world="drawtext=fontfile=$font:fontsize=24:fontcolor=0xf5fff8:y=1162:x=(w-text_w)/2"
  local input=(-f rawvideo -pixel_format rgb24 -video_size 540x1080 -framerate 30)
  ffmpeg -v error -y "${input[@]}" -i "$temp/v03.rgb" "${input[@]}" -i "$temp/v04.rgb" \
    -filter_complex "
    hstack,pad=1080:1200:0:64:0x06141c,
    drawbox=x=538:y=64:w=4:h=1080:c=0x06141c:t=fill,
    $title:fontcolor=0xa7bfc4:text='0.3    Free flight':x=270-text_w/2,
    $title:fontcolor=0x9affdf:text='0.4    Descent':x=810-text_w/2,
    $world:text='Living Architecture':enable='lt(n,300)',
    $world:text='Organic Abyss':enable='between(n,300,599)',
    $world:text='Geometric Labyrinth':enable='gte(n,600)'
    " -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 20 -movflags +faststart \
    output/ScaleComparison.mp4
}

encode_deep() {
  ffmpeg -v error -y -f rawvideo -pixel_format rgb24 -video_size 540x1206 -framerate 30 \
    -i "$temp/deep.rgb" -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 19 \
    -movflags +faststart output/DeepDive.mp4
}

if [ "${1:-all}" != deep ]; then
  git archive concept-03 flight | tar -xC "$temp"
  capture_flight "$temp/flight" version "$temp/v03.rgb" 1080 900
  mkdir "$temp/old"
  git archive concept-04 flight | tar -xC "$temp/old"
  capture_flight "$temp/old/flight" version "$temp/v04.rgb" 1080 900
  encode_comparison
fi
if [ "${1:-all}" != comparison ]; then
  capture_flight flight deep "$temp/deep.rgb" 1206 1350
  encode_deep
fi
