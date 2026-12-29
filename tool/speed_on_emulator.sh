#!/usr/bin/env bash
# Runs the speed run of engine_lab on a connected emulator and shows its
# numbers. They say which part is slow and whether a change helps. They are not
# a phone's numbers. Needs an emulator image that allows root.
# Usage: speed_on_emulator.sh <engine_lab.apk> <how often to load the gallery> [<earlier.apk>]
# With an earlier build, that one runs too, on the same emulator and images, and every
# image is compared. PART says which goes first: an odd number begins with the new one.
# PEOPLE=1 adds the photos from tool/people_photos.py.
# BEHIND=1 runs once more with another app in front, for the memory.
# SHAPES=1 gives every image a shape of its own, as in a real gallery.
# FIRST=<seconds> measures only how a search begins: each build twice, by turns, and stopped after
# so many seconds. Nothing the phone has read before is in its memory then.
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
times="${2:?number missing}"
earlier="${3:-}"
app=app.shuddhify.engine_lab
files="/data/user/0/$app/files"
out=out/speed
log="$out/logcat.txt"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  grep -aE "SPEED_RUN|FATAL|F DEBUG" "$log" | tail -60 | cut -c1-300 || true
  exit 1
}

# Every further copy gets a few bytes at its end, so that it is a file of its
# own and has to be read again.
rm -rf out/speed-gallery
python3 - "$times" <<'PY'
import pathlib, sys
source, target = pathlib.Path("testdata/gallery"), pathlib.Path("out/speed-gallery")
for file in source.rglob("*"):
    if not file.is_file():
        continue
    data = file.read_bytes()
    for turn in range(int(sys.argv[1])):
        name = file.name if turn == 0 else f"{file.stem}-{turn}{file.suffix}"
        copy = target / file.relative_to(source).with_name(name)
        copy.parent.mkdir(parents=True, exist_ok=True)
        copy.write_bytes(data + b"\0" * turn)
PY
if [ "${SHAPES:-0}" = 1 ]; then
  "${PYTHON:-python3}" - <<'PY'
import pathlib, random
from PIL import Image
random.seed(1)
for file in sorted(pathlib.Path("out/speed-gallery").rglob("*")):
    if file.suffix.lower() not in (".jpg", ".jpeg", ".png"):
        continue
    with Image.open(file) as image:
        size = [round(side * random.uniform(0.7, 1)) for side in image.size]
        image.resize(size).save(file)
PY
fi
if [ "${PEOPLE:-0}" = 1 ]; then
  mkdir -p out/speed-gallery/Pictures/WhatsApp/people
  find out/people/Android -name '*.jpg' -exec cp {} out/speed-gallery/Pictures/WhatsApp/people/ \;
fi
expected="$(find out/speed-gallery -type f | wc -l)"

bash tool/adb_root.sh
adb logcat -G 16M
# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  adb push out/speed-gallery/. /sdcard/ >"$out/push.txt" 2>&1 && break
  [ "$try" -lt 12 ] || fail "The images could not be copied."
  sleep 5
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
for _ in $(seq 120); do
  listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -ge "$expected" ] && break
  sleep 3
done
[ "$listed" -ge "$expected" ] || fail "The phone lists only $listed of $expected images."

rm -f "$out/numbers.txt" "$out"/ticks*.txt
# How much memory the app's pictures take, in KB, as Google counts them.
pictures() {
  adb shell dumpsys meminfo "$app" | tr -d '\r' \
    | awk '/Bitmap \((non)?malloced\):/ { sum += $NF } END { print sum + 0 }'
}

# measure <name> <apk> [behind]
measure() {
  local behind="${3:-}" most=0 now
  adb install -r -d "$2"
  adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES
  owner="$(adb shell stat -c %u "/data/user/0/$app")"
  adb shell "mkdir -p $files; printf '%s' '${FIRST:-}' > $files/speed-run; chown -R $owner:$owner $files; restorecon -R $files"
  adb logcat -c
  [ -z "${FIRST:-}" ] || adb shell "sync; echo 3 > /proc/sys/vm/drop_caches"
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  if [ -n "$behind" ]; then
    # The first shelf is there by then, and the models are loaded.
    sleep 40
    adb shell input keyevent KEYCODE_HOME
  fi
  sleep 2
  pid="$(adb shell pidof "$app" || true)"
  end=$((SECONDS + 60 + expected * 2))
  next=$SECONDS
  until adb logcat -d -s flutter >"$log" && grep -aqE "SPEED_RUN finished" "$log"; do
    ! grep -aq "SPEED_RUN failed" "$log" || fail "The run failed."
    [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
    [ "$(adb shell pidof "$app" || true)" = "$pid" ] || fail "The app stopped or restarted."
    if [ "$behind" = behind ]; then
      if grep -aq "SPEED_RUN searched" "$log"; then
        adb shell am start -W -n "$app/.MainActivity" >/dev/null
        behind=over
      else
        now="$(pictures)"
        [ "${now:-0}" -le "$most" ] || most="$now"
      fi
    fi
    if [ "$SECONDS" -ge "$next" ]; then
      [ -z "$behind" ] || adb shell dumpsys activity oom | grep "$app" | head -2 || true
      adb shell dumpsys meminfo "$app" | grep -E "(Java Heap|Native Heap|Code|Private Other|TOTAL PSS):" || true
      next=$((SECONDS + 60))
    fi
    sleep 5
  done
  if [ -n "${FIRST:-}" ]; then
    { echo "$1"; sed -n 's/.*SPEED_RUN //p' "$log"; echo; } | tee -a "$out/numbers.txt"
    adb uninstall "$app" >/dev/null
    return
  fi
  local ticks="$out/ticks-${1// /-}.txt"
  # Which shelf each image is on, whether it is ticked, and all that led to it.
  adb shell "sqlite3 /data/user/0/$app/no_backup/scan.db \"SELECT folder || name || '|' || coalesce(shelf, '')
      || '|' || ticked FROM images\"" | tr -d '\r' >"$ticks"
  adb shell "sqlite3 /data/user/0/$app/no_backup/scan.db \"SELECT json_object('path', folder || name,
      'shelf', shelf, 'ticked', ticked, 'reasons', reasons, 'guards', guards, 'words', words,
      'safety', safety) FROM images ORDER BY folder, name\"" | tr -d '\r' >"$out/facts-${1// /-}.jsonl"
  {
    echo "$1"
    echo "EMULATOR, not a phone. $(nproc) processors of $(lscpu | sed -n 's/^Model name: *//p')"
    sed -n 's/.*SPEED_RUN //p' "$log"
    [ -z "$behind" ] || echo "Pictures behind other apps: at most $((most / 1024)) MiB (limit 200 MB)"
    python3 tool/score_speed.py "$ticks"
    # What the second look for people did.
    adb shell "sqlite3 /data/user/0/$app/no_backup/scan.db \"SELECT 'Ticked: ' || sum(ticked)
      || ', looked at twice: ' || sum(safety LIKE '%\\\"twice\\\":true%')
      || ', held back because of people: ' || sum(safety LIKE '%\\\"twice\\\":true%'
        AND (safety LIKE '%\\\"person\\\":true%' OR safety NOT LIKE '%\\\"faces\\\":[]%'))
      FROM images\"" | tr -d '\r'
    # Drawn flowers and cups that were taken for a face.
    adb shell "sqlite3 /data/user/0/$app/no_backup/scan.db \"SELECT '  not sure, a face: ' || folder || name
      FROM images WHERE shelf = 'notSure' AND safety NOT LIKE '%\\\"faces\\\":[]%'\"" | tr -d '\r'
  } | tee -a "$out/numbers.txt"
  adb uninstall "$app" >/dev/null
}
[ -z "${FIRST:-}" ] || echo "EMULATOR, not a phone. $(adb shell nproc | tr -d '\r') of $(nproc) processors" \
  | tee -a "$out/numbers.txt"
if [ -n "$earlier" ] && [ $((${PART:-0} % 2)) = 1 ]; then
  measure "Now" "$apk"
  measure "Before" "$earlier"
else
  [ -z "$earlier" ] || measure "Before" "$earlier"
  measure "Now" "$apk"
fi
if [ -n "$earlier" ] && [ -z "${FIRST:-}" ]; then
  python3 tool/score_speed.py --compare "$out/facts-Before.jsonl" "$out/facts-Now.jsonl" | tee -a "$out/numbers.txt"
fi
if [ -n "${FIRST:-}" ]; then
  [ -z "$earlier" ] || measure "Before, again" "$earlier"
  measure "Now, again" "$apk"
fi
[ "${BEHIND:-0}" != 1 ] || measure "Now, behind another app" "$apk" behind
[ -z "${GITHUB_STEP_SUMMARY:-}" ] || { echo '```'; cat "$out/numbers.txt"; echo '```'; } >>"$GITHUB_STEP_SUMMARY"
