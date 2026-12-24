#!/usr/bin/env bash
# TEMPORARY: proves that the workflow works. Removed before merging.
set -euo pipefail
cd "$(dirname "$0")/../../.."
mkdir -p out/walk
ls testdata/gallery | head
find testdata/gallery -type f | wc -l
adb install -r apps/app/build/app/outputs/flutter-apk/app-debug.apk
app="$(adb shell pm list packages | tr -d '\r' | grep -m1 shuddhify | cut -d: -f2)"
adb shell monkey -p "$app" -c android.intent.category.LAUNCHER 1
sleep 40
adb exec-out screencap -p >out/walk/first.png
adb shell pidof "$app"
