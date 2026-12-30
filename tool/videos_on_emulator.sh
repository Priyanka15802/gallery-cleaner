#!/usr/bin/env bash
# Looks at the videos from tool/video_greetings.py on a connected emulator, with the
# release build of engine_lab. Fails when a trap stands among the greetings.
# Usage: videos_on_emulator.sh <engine_lab.apk>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
app=app.shuddhify.engine_lab
files="/data/user/0/$app/files"
log=out/greetings/log.txt
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d | grep -aE "VIDEO_RUN|FATAL|F DEBUG|AndroidRuntime| E flutter" | tail -60 | cut -c1-300 || true
  exit 1
}

expected="$(find out/greetings -name '*.mp4' | wc -l)"
adb install -r "$apk"
bash tool/adb_root.sh
adb logcat -G 16M
# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  adb push out/greetings/Android /sdcard/ >out/greetings/push.txt 2>&1 && break
  [ "$try" -lt 12 ] || fail "The videos could not be copied."
  sleep 5
done
# shellcheck source=tool/press.sh
source tool/press.sh
list_images || fail "The phone does not list its videos."
for _ in $(seq 60); do
  listed="$(adb shell content query --uri content://media/external/video/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -ge "$expected" ] && break
  sleep 3
done
[ "$listed" -ge "$expected" ] || fail "The phone lists only $listed of $expected videos."

for what in IMAGES VIDEO; do
  adb shell pm grant "$app" "android.permission.READ_MEDIA_$what" 2>/dev/null \
    || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
done
owner="$(adb shell stat -c %u "/data/user/0/$app" | tr -d '\r')"
adb shell "mkdir -p $files; touch $files/video-run; chown -R $owner:$owner $files; restorecon -R $files"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity" >/dev/null
end=$((SECONDS + 2400))
until adb logcat -d -s flutter | tr -d '\r' | sed -n 's/.*VIDEO_RUN //p' >"$log" && grep -q '^finished' "$log"; do
  ! grep -q '^failed' "$log" || fail "The run failed."
  adb shell pidof "$app" >/dev/null || fail "The app has ended."
  [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
  sleep 5
done
adb shell dumpsys meminfo "$app" | grep -E "(Java Heap|Native Heap|Code|Private Other|TOTAL PSS):" || true
grep -v '^{' "$log"
python3 tool/video_greetings.py score out/greetings "$log"
