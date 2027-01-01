#!/usr/bin/env bash
# Render synchronized 8x tracks. Pass the previous flight/ directory when
# v0.5.2 is unavailable locally. All footage and audio come from the game.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output .tools
temp=$(mktemp -d "$PWD/.tools/horizon.XXXXXXXX")
trap 'rm -rf -- "$temp"' EXIT
export XDG_DATA_HOME="$temp"
styles=false
if [ "${1:-}" = --styles ]; then styles=true; shift; fi
if [ "$#" -eq 0 ]; then
  git archive v0.5.2 flight | tar -x -C "$temp"
else
  mkdir "$temp/flight"
  cp -a "$1/." "$temp/flight/"
fi
capture() {
  local name=$1 path=$2 dest="$temp/$1.rgb" driver=(--audio-driver Dummy)
  if [ "$name" = mix ]; then
    driver=(--write-movie "$temp/mix.avi")
    dest=mix
  fi
  if [ ! -d "$path/.godot/imported" ]; then godot --headless --path "$path" --import; fi
  godot --path "$path" --resolution 160x160 --disable-vsync --fixed-fps 60 "${driver[@]}" \
    --script "$PWD/scripts/horizon.gd" -- "$dest" "${3:-0}" 2>&1 | tee "$temp/$name.log"
  grep -q '^CAPTURE complete' "$temp/$name.log"
  if grep -qE 'SCRIPT ERROR|SHADER ERROR|^ERROR:' "$temp/$name.log"; then exit 1; fi
  if [ "$name" != mix ]; then
    test "$(stat -c %s "$dest")" -eq $((360*804*3*1260))
  fi
}
capture old "$temp/flight"
capture new flight
capture mix flight
diff <(grep '^ROUTE' "$temp/old.log") <(grep '^ROUTE' "$temp/new.log")
diff <(grep '^ROUTE' "$temp/new.log") <(grep '^ROUTE' "$temp/mix.log")

raw=(-f rawvideo -pixel_format rgb24 -video_size 360x804 -framerate 60)
font="drawtext=fontfile=flight/fonts/SpaceGrotesk-Bold.ttf"
world="$font:fontsize=26:fontcolor=0xe9faf9:x=24:y=895"
footer="$world:text='Living Architecture':enable='lt(n,420)',
  $world:text='Organic Abyss':enable='between(n,420,839)',
  $world:text='Geometric Labyrinth':enable='gte(n,840)',
  $font:text='ULTRA    /    8×':fontsize=23:fontcolor=0x88ffdc:x=w-text_w-24:y=897"
codec=(-t 21 -af 'volume=5dB,afade=t=out:st=20:d=1'
  -c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -movflags +faststart -c:a aac -b:a 192k)
ffmpeg -v error -y "${raw[@]}" -i "$temp/old.rgb" "${raw[@]}" -i "$temp/new.rgb" \
  -i "$temp/mix.avi" -filter_complex "
  [0:v][1:v]hstack=2,pad=720:944:0:64:0x07141e,
  drawbox=x=359:y=0:w=2:h=868:color=0x07141e:t=fill,
  $font:text='0.5.2':fontsize=30:fontcolor=0xf7c493:x=180-text_w/2:y=19,
  $font:text='0.6.0':fontsize=30:fontcolor=0x88ffdc:x=540-text_w/2:y=19,
  $footer[v]" -map '[v]' -map 2:a "${codec[@]}" output/FractalDescent-0.6.0-Comparison.mp4

if [ "$styles" = false ]; then exit 0; fi
for i in 1 2; do
  capture "style$i" flight "$i"
  diff <(grep '^ROUTE' "$temp/new.log") <(grep '^ROUTE' "$temp/style$i.log")
done
ffmpeg -v error -y "${raw[@]}" -i "$temp/new.rgb" "${raw[@]}" -i "$temp/style1.rgb" \
  "${raw[@]}" -i "$temp/style2.rgb" -i "$temp/mix.avi" -filter_complex "
  [0:v][1:v][2:v]hstack=3,pad=1080:944:0:64:0x07141e,
  drawbox=x=359:y=0:w=2:h=868:color=0x07141e:t=fill,
  drawbox=x=719:y=0:w=2:h=868:color=0x07141e:t=fill,
  $font:text='Lumina':fontsize=27:fontcolor=0x88ffdc:x=180-text_w/2:y=20,
  $font:text='Iridescence':fontsize=27:fontcolor=0xbcb7ff:x=540-text_w/2:y=20,
  $font:text='Monolith':fontsize=27:fontcolor=0xf7c493:x=900-text_w/2:y=20,
  $footer[v]" -map '[v]' -map 3:a "${codec[@]}" output/FractalDescent-0.6.0-Styles.mp4
