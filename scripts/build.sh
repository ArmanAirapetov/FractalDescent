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
godot --headless --path flight --import
if [ "${1:-all}" != web ]; then
  godot --headless --path flight --export-debug Android "$PWD/output/FractalDescent.apk"
fi
if [ "${1:-all}" != android ]; then
  godot --headless --path flight --export-release Web "$PWD/output/web/index.html"
  node scripts/offline.mjs
  (cd output/web && zip -q -FS ../FractalDescent-Web.zip ./*)
fi
