#!/usr/bin/env bash
# Scans the photos of people from tool/people_photos.py on a connected emulator, with
# the release build of engine_lab. Fails when one is ticked.
# Usage: people_on_emulator.sh <engine_lab.apk>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
app=app.shuddhify.engine_lab
files="/data/user/0/$app/files"
log=out/people/log.txt
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d | grep -aE "PEOPLE_RUN|FATAL|F DEBUG|AndroidRuntime| E flutter" | tail -60 | cut -c1-300 || true
  exit 1
}

expected="$(find out/people -name '*.jpg' | wc -l)"
adb install -r "$apk"
# Right after an installation the emulator sometimes closes the connection.
for try in $(seq 5); do
  adb root && break
  [ "$try" -lt 5 ] || { echo "::error::The emulator does not give root access."; exit 1; }
  sleep 5
  adb wait-for-device
done
adb wait-for-device
adb logcat -G 16M
# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  adb push out/people/Android /sdcard/ >out/people/push.txt 2>&1 && break
  [ "$try" -lt 12 ] || fail "The images could not be copied."
  sleep 5
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
for _ in $(seq 60); do
  listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -ge "$expected" ] && break
  sleep 3
done
[ "$listed" -ge "$expected" ] || fail "The phone lists only $listed of $expected images."

adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
  || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
owner="$(adb shell stat -c %u "/data/user/0/$app" | tr -d '\r')"
adb shell "mkdir -p $files; touch $files/people-run; chown -R $owner:$owner $files; restorecon -R $files"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity" >/dev/null
end=$((SECONDS + 1500))
until adb logcat -d -s flutter | tr -d '\r' | sed -n 's/.*PEOPLE_RUN //p' >"$log" && grep -q '^finished' "$log"; do
  ! grep -q '^failed' "$log" || fail "The run failed."
  [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
  sleep 5
done
adb logcat -d -s MEMTRY || true
adb shell dumpsys meminfo "$app" | grep -E "(Java Heap|Native Heap|Code|Private Other|TOTAL PSS):" || true
grep -v '^{' "$log"
python3 tool/people_photos.py score out/people "$log"
