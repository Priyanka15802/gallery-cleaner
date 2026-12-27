#!/usr/bin/env bash
# Lets a search of 3,000 images go on behind other apps on a connected emulator, without a
# charger, with a dark screen and with Android asleep (Doze). Then taps Stop in the
# notification, lets the search rest, closes the app, forbids notices, kills the app and lets
# Android's time run out. Uses a release build of engine_lab that was made with
# `-P searchBehind=true`. It deletes the app's data, so it refuses to run on a real phone.
# Needs an emulator image that allows root, and Pillow for drawing.
# Usage: behind_on_emulator.sh <engine_lab.apk>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
app=app.shuddhify.engine_lab
data="/data/user/0/$app"
out="out/behind"
log="$out/run.txt"
count=3000
title="Looking for forwards"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }
api="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"

fail() {
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/screen.png" || true
  services >"$out/services.txt" || true
  adb shell dumpsys power >"$out/power.txt" || true
  adb shell dumpsys notification --noredact >"$out/notifications.txt" || true
  adb shell cat /sdcard/screen.xml 2>/dev/null | grep -oE '(text|content-desc)="[^"]+"' | head -40 || true
  grep -aE "HARD_RUN|FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter|SearchBehind|ForegroundService|Killing.*engine_lab|Start proc.*engine_lab" "$out/logcat.txt" | tail -60 | cut -c1-300 || true
  exit 1
}
# wait_for <what> <seconds> <command...>
wait_for() {
  local what="$1" end=$((SECONDS + $2))
  shift 2
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || fail "Waited in vain: $what."
    sleep 2
  done
}
# shellcheck source=tool/press.sh
source tool/press.sh

# What the app has said since it was last opened.
said() {
  adb logcat -d -s flutter 2>/dev/null | tr -d '\r' | sed -n 's/.*HARD_RUN //p' \
    | awk '/^start / { text = "" } { text = text $0 "\n" } END { printf "%s", text }' >"$log" || true
}
is_new_run() { said && grep -qE '^start ' "$log" && [ "$(head -1 "$log")" != "$last_run" ]; }
has_said() { said && grep -aqE "$1" "$log"; }
db() { adb shell "sqlite3 $data/no_backup/scan.db '$1'" 2>/dev/null | tr -d '\r'; }
read_now() { db 'SELECT count(*) FROM images WHERE finished = 1' || true; }
# Asks again while the app is just writing.
count_now() {
  local now=""
  until [ -n "$now" ]; do now="$(read_now)"; done
  echo "$now"
}
has_read() { [ "$(read_now)" -ge "$1" ] 2>/dev/null; }
goes_on() { wait_for "the search to go on: $1" 120 has_read $(($(count_now) + 30)); }
stands_still() {
  local before
  sleep 8
  before="$(count_now)"
  sleep "$2"
  [ "$(count_now)" = "$before" ] || fail "It goes on reading: $1."
}
services() { adb shell dumpsys activity services "$app"; }
is_behind() { services | grep -A40 "ServiceRecord.*SearchBehindService" | grep "isForeground=true" >/dev/null; }
is_not_behind() { ! services | grep "ServiceRecord.*SearchBehindService" >/dev/null; }
is_planned() { adb shell dumpsys jobscheduler "$app" | grep "JOB #u.*FinishSearchService" >/dev/null; }
is_awake() { adb shell dumpsys power | grep "PARTIAL_WAKE_LOCK.*engine:search" >/dev/null; }
is_not_awake() { ! is_awake; }
notices() { adb shell dumpsys notification --noredact | grep -A60 "NotificationRecord.*pkg=$app" || true; }
has_notice() { notices | grep "channel=search_behind" >/dev/null; }
has_no_notice() { ! has_notice; }
pid() { adb shell pidof "$app" | tr -d '\r' || true; }
is_open() { adb shell dumpsys activity activities | grep -iE "ResumedActivity.*$app" >/dev/null; }
is_closed() { ! adb shell dumpsys activity activities | grep -E "Hist +#.*$app" >/dev/null; }
# As a swipe in the list of recent apps does.
swipe_away() {
  local task
  task="$(adb shell am stack list | tr -d '\r' | awk -v app="$app/" \
    'match($0, /(Stack|Task) id=[0-9]+/) { id = substr($0, RSTART, RLENGTH); sub(/.*=/, "", id) } index($0, app) { print id; exit }')"
  [ -n "$task" ] || { adb shell am stack list || true; fail "The app has no task."; }
  adb shell am stack remove "$task"
  wait_for "the app's screen to go" 30 is_closed
}
unplug() { adb shell dumpsys battery unplug; }
wake() {
  adb shell dumpsys deviceidle unforce >/dev/null
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell wm dismiss-keyguard || true
  sleep 2
}
# The person goes to another app, the screen goes dark, and Android sleeps as deeply as it can.
leave() {
  adb shell input keyevent KEYCODE_HOME
  sleep 2
  adb shell input keyevent KEYCODE_SLEEP
  sleep 2
  adb shell dumpsys deviceidle force-idle | tail -1
  adb shell dumpsys power | grep -m1 "mWakefulness=" || true
}
open_app() {
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  wait_for "the app to open" 60 is_new_run
  last_run="$(head -1 "$log")"
  has_said '^behind true' || fail "The app says that this build cannot do it."
}
allow_notices() { adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS 2>/dev/null || true; }
# As if newly installed.
prepare() {
  local owner
  wake
  adb shell pm clear "$app" >/dev/null
  owner="$(adb shell stat -c %u "$data" | tr -d '\r')"
  adb shell "mkdir -p $data/files; echo behind > $data/files/hard-run.txt; chown -R $owner:$owner $data/files; restorecon -R $data/files"
  adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
    || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
}
begin() {
  open_app
  wait_for "the first images" 300 has_read 40
  wait_for "the service" 30 is_behind
}
no_crash() {
  adb logcat -d >"$out/logcat-$1.txt"
  if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat-$1.txt" | grep -aq "$app"; then
    fail "The app crashed: $1."
  fi
  if grep -aqE "HARD_RUN error|while finishing a search|while scanning the gallery|while noting that" "$out/logcat-$1.txt"; then
    fail "The engine threw an error: $1."
  fi
}

# An adb call that never comes back says where, and what the app and its threads do.
adb() {
  local code=0
  timeout -k 5 "${ADB_LIMIT:-90}" adb "$@" || code=$?
  if [ "$code" = 124 ] || [ "$code" = 137 ]; then
    echo "HANG $(date -u +%T): adb $*" | cut -c1-200 >&2
    if [ -z "${TELLING:-}" ]; then TELLING=1 ADB_LIMIT=20 tell_all >&2 || true; fi
  fi
  return "$code"
}
tell_all() {
  local p; p="$(adb shell pidof "$app" | tr -d '\r' || true)"
  adb logcat -d >/tmp/all.txt || true
  echo "---- log of $p"
  awk -v p="$p" '$3 == p' /tmp/all.txt | tail -40 | cut -c1-220
  echo "---- system"
  grep -aE "ANR|not responding|lowmem|lmkd|Watchdog|ActivityTaskManager|WindowManager|SurfaceFlinger|gralloc|goldfish|EGL|Vulkan" /tmp/all.txt | tail -25 | cut -c1-220 || true
  echo "---- traces"
  adb shell "for t in /proc/$p/task/*; do echo \"\$(cat \$t/comm) \$(cat \$t/wchan) \$(grep State \$t/status)\"; done" | sort | uniq -c || true
  adb shell "debuggerd -b $p" >/tmp/trace.txt 2>&1 || true
  grep -aE -A16 '^"(.*engine_lab|app.shuddhify.*|Sqflite|1.ui|1.raster|.*raster|.*\.ui|DartWorker)' /tmp/trace.txt | cut -c1-170 | head -170 || true
  echo "---- end"
}

adb install -r "$apk" >/dev/null
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
last_run=""
unplug
drawn="$(($(wc -l <testdata/labels.csv) - 1))"
more="/sdcard/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
"${PYTHON:-python3}" - "$out/more.tar" $((count - drawn)) <<'PY'
import io, random, sys, tarfile
from PIL import Image
draw = random.Random(7)
with tarfile.open(sys.argv[1], "w") as tar:
    for i in range(int(sys.argv[2])):
        # Soft colours without a word, as large as a forwarded image. No drawn image has this day.
        small = Image.frombytes("RGB", (8, 6), draw.randbytes(144))
        data = io.BytesIO()
        small.resize((1280, 960), Image.BICUBIC).save(data, "JPEG", quality=60)
        file = tarfile.TarInfo(f"IMG-20200101-WA{i:04}.jpg")
        file.size, file.mode, file.uid, file.gid = data.tell(), 0o664, 1023, 1023
        data.seek(0)
        tar.addfile(file, data)
PY
copy() { adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1; }
listed() {
  local now
  now="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  echo "The phone lists $now"
  [ "$now" -ge "$count" ]
}
wait_for "copying the images" 180 copy
adb shell mkdir -p "'$more'"
adb push "$out/more.tar" /data/local/tmp/more.tar | tail -1
rm "$out/more.tar"
adb shell "cd '${more/\/sdcard//data/media/0}' && tar -xf /data/local/tmp/more.tar && rm /data/local/tmp/more.tar && restorecon -R ."
list_images
wait_for "the phone to list them" 300 listed

prepare
allow_notices
begin
bad=0
for turn in $(seq "${TURNS:-30}"); do
  swipe_away
  goes_on "alone $turn"
  # Not always at the same moment of an image.
  sleep "0.$((RANDOM % 10))"
  adb logcat -c || true
  start=$(date +%s%N)
  adb shell am start -W -n "$app/.MainActivity" >/dev/null || true
  until has_said '^(listing|copies|reading) '; do
    if [ $(( ($(date +%s%N) - start) / 1000000000 )) -gt 40 ]; then
      echo "TURN $turn: STUCK"; bad=$((bad + 1)); tell_all
      break
    fi
    sleep 0.3
  done
  echo "TURN $turn: $(( ($(date +%s%N) - start) / 1000000 )) ms, read $(count_now); $(adb logcat -d -s flutter SearchBehind | grep -aoE '^[0-9-]+ [0-9:.]+|HARD_RUN .*' | paste - - | grep -aE 'start|notice before|listing|copies' | awk '{print $2,$4,$5}' | paste -sd'|')"
  if ! has_said '^(copies|reading) '; then
    adb shell am force-stop "$app"
    prepare; allow_notices; adb logcat -c; last_run=""; begin
  else
    sleep 6
  fi
done
echo "STUCK $bad"
