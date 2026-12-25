#!/usr/bin/env bash
# Trial only.
set -euo pipefail
cd "$(dirname "$0")/.."
app=app.shuddhify.engine_lab
home="/data/user/0/$app/files/trial"
mkdir -p out/trial
nproc; lscpu | grep 'Model name'; free -m
adb install -r apps/engine_lab/build/app/outputs/flutter-apk/app-release.apk
adb root; adb wait-for-device; adb logcat -G 16M
owner="$(adb shell stat -c %u "/data/user/0/$app")"
adb shell mkdir -p "$home"
adb push testdata/gallery "$home/" | tail -1
adb shell "chown -R $owner:$owner /data/user/0/$app/files; restorecon -R /data/user/0/$app/files"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity"
for _ in $(seq 400); do
  adb logcat -d -s flutter TRIAL AndroidRuntime >out/trial/log.txt
  grep -aqE 'TRIAL_RUN (finished|failed)' out/trial/log.txt && break
  sleep 5
done
grep -a -E 'TRIAL_RUN|AndroidRuntime' out/trial/log.txt
adb pull "$home/" out/trial/pulled >/dev/null || true
rm -rf out/trial/pulled/gallery out/trial/pulled/trial/gallery
python3 tool/trial_numbers.py || true
adb shell rm -rf "$home"
bash tool/speed_on_emulator.sh apps/engine_lab/build/app/outputs/flutter-apk/app-release.apk 1
