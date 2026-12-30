#!/usr/bin/env bash
set -euo pipefail
sleep 30
id="$(sed -n 's/.*applicationId = "\(.*\)".*/\1/p' apps/app/android/app/build.gradle.kts | head -1)"
for turn in 1 2 3 4; do
  for name in before after; do
    adb uninstall "$id" >/dev/null 2>&1 || true
    adb install -r "$name.apk" >/dev/null
    adb logcat -c
    adb shell monkey -p "$id" -c android.intent.category.LAUNCHER 1 >/dev/null
    for _ in $(seq 40); do
      sleep 2
      if adb logcat -d -s flutter | grep "SCROLL $name"; then break; fi
    done
    adb logcat -d -s flutter | grep -i "exception\|error" | head -5 || true
    [ "$turn" = 1 ] && adb exec-out screencap -p >"$name.png" || true
  done
done
