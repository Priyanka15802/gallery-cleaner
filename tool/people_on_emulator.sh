#!/usr/bin/env bash
# Scans the photos of people from tool/people_photos.py on a connected emulator, with
# the release build of engine_lab. Fails when one is ticked.
# With "posters", the drawn posters of tool/posters.py instead. Fails when anything
# else stands beside them.
# With "news", the drawn news, tips and messages of tool/news.py (C51). Fails when
# anything else stands beside them.
# With "look", the images of tool/take_a_look.py. Fails when "Tick all" would take one
# on which our careful look finds a person.
# With "own", the camera's photos of tool/own_photos.py. Fails when a group mixes two
# moments, or anything is ticked.
# Usage: people_on_emulator.sh <engine_lab.apk> [people|posters|news|look|own]
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
what="${2:-people}"
app=app.shuddhify.engine_lab
files="/data/user/0/$app/files"
log="out/$what/log.txt"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d | grep -aE "PEOPLE_RUN|FATAL|F DEBUG|AndroidRuntime| E flutter" | tail -60 | cut -c1-300 || true
  exit 1
}

# Those of the camera are for "one own photo".
expected="$(find "out/$what" -name '*.jpg' | wc -l)"
adb install -r "$apk"
bash tool/adb_root.sh
adb logcat -G 16M
# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  # shellcheck disable=SC2046
  adb push $(ls -d "out/$what"/{Android,DCIM} 2>/dev/null) /sdcard/ >"out/$what/push.txt" 2>&1 && break
  [ "$try" -lt 12 ] || fail "The images could not be copied."
  sleep 5
done
# shellcheck source=tool/press.sh
source tool/press.sh
list_images || fail "The phone does not list its images."
for _ in $(seq 60); do
  listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -ge "$expected" ] && break
  sleep 3
done
[ "$listed" -ge "$expected" ] || fail "The phone lists only $listed of $expected images."

adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
  || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
owner="$(adb shell stat -c %u "/data/user/0/$app" | tr -d '\r')"
adb shell "mkdir -p $files; touch $files/$what-run; chown -R $owner:$owner $files; restorecon -R $files"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity" >/dev/null
end=$((SECONDS + ${LONGEST:-1500}))
until adb logcat -d -s flutter | tr -d '\r' | sed -n 's/.*PEOPLE_RUN //p' >"$log" && grep -q '^finished' "$log"; do
  ! grep -q '^failed' "$log" || fail "The run failed."
  [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
  sleep 5
done
adb shell dumpsys meminfo "$app" | grep -E "(Java Heap|Native Heap|Code|Private Other|TOTAL PSS):" || true
grep -v '^{' "$log"
case "$what" in
  posters) python3 tool/posters.py score out/posters "$log" ;;
  news) python3 tool/news.py score out/news "$log" ;;
  own) python3 tool/own_photos.py score out/own "$log" ;;
  look) python3 tool/take_a_look.py score out/look "$log" ;;
  *) python3 tool/people_photos.py score out/people "$log" ;;
esac
