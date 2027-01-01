#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p output/web .tools/config/godot
export XDG_CONFIG_HOME="$PWD/.tools/config"
export JAVA_HOME="${FLIGHT_JAVA:-/usr/lib/jvm/java-17-openjdk-amd64}"
export ANDROID_SDK_ROOT="${FLIGHT_SDK:-$HOME/Android/sdk}"
export ANDROID_HOME="$ANDROID_SDK_ROOT"
export PATH="$JAVA_HOME/bin:$ANDROID_SDK_ROOT/platform-tools:$PATH"
cat > "$XDG_CONFIG_HOME/godot/editor_settings-4.7.tres" <<CONFIG
[gd_resource type="EditorSettings" format=3]
[resource]
editor/import/use_multiple_threads = false
export/android/shutdown_adb_on_exit = false
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ANDROID_SDK_ROOT"
export/android/debug_keystore = "$HOME/.android/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
CONFIG
if [ "${1:-all}" = benchmark ]; then
  # Isolate the automated flight, Android package, saves and signing key.
  # The normal build must never contain the test driver.
  temp=$(mktemp -d "$PWD/.tools/soak.XXXXXXXX")
  trap 'rm -rf -- "$temp"' EXIT
  cp -a flight "$temp/flight"
  cp tests/soak.gd "$temp/flight/"
  sed -i 's|res://main.gd|res://soak.gd|' "$temp/flight/main.tscn"
  sed -i -e 's/com\.fractaldescent\.flight/com.fractaldescent.perf060/' \
    -e 's/package\/signed=true/package\/signed=false/' \
    -e 's/package\/name="Fractal Descent"/package\/name="Descent Test"/' \
    "$temp/flight/export_presets.cfg"
  grep -q '^package/unique_name="com.fractaldescent.perf060"$' "$temp/flight/export_presets.cfg"
  godot --headless --path "$temp/flight" --import
  godot --headless --path "$temp/flight" --export-release Android "$temp/test.apk"
  sdk_tools=$(find "$ANDROID_SDK_ROOT/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
  "$sdk_tools/apksigner" sign --ks "$HOME/.android/debug.keystore" --ks-key-alias androiddebugkey \
    --ks-pass pass:android --v4-signing-enabled false --out .tools/FractalDescent-Benchmark.apk "$temp/test.apk"
  exit 0
fi
godot --headless --path flight --import
if [ "${1:-all}" != web ]; then
  godot --headless --path flight --export-debug Android "$PWD/output/FractalDescent.apk"
fi
if [ "${1:-all}" != android ]; then
  godot --headless --path flight --export-release Web "$PWD/output/web/index.html"
  node scripts/offline.mjs
  (cd output/web && zip -q -FS ../FractalDescent-Web.zip ./*)
fi
