#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
adb -d install --no-incremental -r output/FractalDescent.apk
adb -d shell am start -W -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -p com.fractaldescent.flight
