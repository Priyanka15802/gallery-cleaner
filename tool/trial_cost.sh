#!/usr/bin/env bash
# Trial only: what each step costs for one image, with nothing beside it.
set -euo pipefail
cd "$(dirname "$0")/.."
app=app.shuddhify.engine_lab
files="/data/user/0/$app/files"
mkdir -p out/speed
bash tool/adb_root.sh
adb logcat -G 16M
for try in $(seq 12); do
  adb push testdata/gallery/. /sdcard/ >/dev/null 2>&1 && adb shell mkdir -p /sdcard/Pictures/people \
    && adb push out/people/Android/. /sdcard/Pictures/people/ >/dev/null 2>&1 && break
  sleep 5
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
sleep 30
adb install -r "$1"
adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES
owner="$(adb shell stat -c %u "/data/user/0/$app")"
adb shell "mkdir -p $files; echo ${PART:-0} > $files/cost-run; chown -R $owner:$owner $files; restorecon -R $files"
adb logcat -c
adb shell am start -W -n "$app/.MainActivity"
adb shell svc power stayon true
adb logcat -v raw -s COST > out/speed/cost.txt &
log=$!
end=$((SECONDS + 5400))
until grep -qE '^(finished|failed)' out/speed/cost.txt; do
  [ "$SECONDS" -lt "$end" ] || break
  adb shell pidof "$app" >/dev/null || { adb logcat -d | grep -E "AndroidRuntime|DEBUG" | tail -40; break; }
  sleep 10
done
kill $log || true
grep memory out/speed/cost.txt; tail -2 out/speed/cost.txt; wc -l out/speed/cost.txt
echo COST_BEGIN; cat out/speed/cost.txt; echo COST_END
