#!/usr/bin/env bash
# Tries the festival check on a connected emulator with the release build of
# engine_lab: sets the date to the day after Christmas, lets 25 images arrive,
# closes the app, and has Android start the daily check. Changes the date and
# the gallery, so it refuses to run on a real phone.
# Usage: reminders_on_emulator.sh <engine_lab.apk>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
app=app.shuddhify.engine_lab
job=21320 # JOB in Reminders.kt
out=out/reminders
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/screen.png" || true
  adb shell dumpsys jobscheduler "$app" >"$out/jobs.txt" || true
  grep -E "flutter|AndroidRuntime|JobScheduler|FestivalCheck" "$out/logcat.txt" | tail -60 | cut -c1-300 || true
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

# press <button>: finds it on the screen by its name.
press() {
  local spot
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || return 1
  spot="$(adb shell cat /sdcard/screen.xml | python3 -c '
import re, sys
for node in re.findall(r"<node [^>]*>", sys.stdin.read()):
    if re.search(r"(content-desc|text)=\"%s\"" % sys.argv[1], node):
        l, t, r, b = map(int, re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node).groups())
        print((l + r) // 2, (t + b) // 2)
        break
' "$1")"
  [ -n "$spot" ] || return 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
}

is_scheduled() { adb shell dumpsys jobscheduler "$app" | grep -q "FestivalCheckService"; }
is_closed() { [ -z "$(adb shell pidof "$app" || true)" ]; }
# Android closes only an app that is idle, so this asks again until it is.
closes() { adb shell am kill "$app" && is_closed; }
listed() { adb shell content query --uri content://media/external/images/media --projection _display_name | grep -c 'WA0' || true; }
all_listed() { [ "$(listed)" -ge "$expected" ]; }
notices() { adb shell dumpsys notification --noredact | grep -c "NotificationRecord.*pkg=$app" || true; }
has_notice() { [ "$(notices)" -ge 1 ]; }
is_running() { ! is_closed; }

bash tool/adb_root.sh
adb shell settings put global auto_time 0
adb shell date 122609002026.00
adb install -r "$apk"
adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
  || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS 2>/dev/null || true
adb logcat -c

echo "Turning reminders on"
adb shell am start -W -n "$app/.MainActivity" >/dev/null
wait_for "the button" 90 press turnOnReminders
wait_for "the daily check in Android's list" 30 is_scheduled

# receive <first> <last>: images arrive on WhatsApp.
receive() {
  local folder="$out/new/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
  mkdir -p "$folder"
  python3 - "$folder" "$1" "$2" <<'PY'
import pathlib, struct, sys, zlib
def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
for i in range(int(sys.argv[2]), int(sys.argv[3]) + 1):
    # One pixel each, no two alike.
    (pathlib.Path(sys.argv[1]) / f"IMG-20261225-WA{i:04}.png").write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes([0, i, 90, 90]))) + chunk(b"IEND", b""))
PY
  expected="$2"
  wait_for "copying the images" 60 copy
  adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
  wait_for "the gallery to list them" 60 all_listed
}
copy() { adb push "$out/new/." /sdcard/ >/dev/null 2>&1; }

echo "25 images arrive"
sleep 2
receive 1 25

echo "Closing the app, then Android starts the check"
adb shell input keyevent KEYCODE_HOME
sleep 3
wait_for "the app to close" 30 closes
is_scheduled || fail "The daily check was lost when the app closed."
adb shell cmd jobscheduler run -f "$app" "$job"
wait_for "a notice" 60 has_notice
adb shell dumpsys notification --noredact | grep -A60 "NotificationRecord.*pkg=$app" >"$out/notice.txt"
grep -E "android.(title|text)=" "$out/notice.txt" | sort -u
grep -q "25 new images" "$out/notice.txt" || fail "The notice does not say 25."
adb shell cmd statusbar expand-notifications && sleep 2
adb exec-out screencap -p >"$out/notice.png"
adb shell cmd statusbar collapse

echo "The next day 25 more arrive, and the check stays silent"
wait_for "the check to end" 30 closes
adb shell date 122709002026.00
receive 26 50
adb shell cmd jobscheduler run -f "$app" "$job"
wait_for "the second check to start" 30 is_running
sleep 20
adb shell dumpsys notification --noredact | grep -A60 "NotificationRecord.*pkg=$app" >"$out/notice-2.txt" || true
! grep -q "50 new images" "$out/notice-2.txt" || fail "It told the person twice."
adb shell cat "/data/data/$app/no_backup/reminder_notices.json" | tee "$out/notices.json"
echo
[ "$(grep -o '"festival"' "$out/notices.json" | wc -l)" = 1 ] || fail "It should remember one notice."
adb logcat -d >"$out/logcat.txt"
if grep -E "FATAL EXCEPTION|Fatal signal" -A3 "$out/logcat.txt" | grep -q "$app"; then fail "The app crashed."; fi
if grep -q "while looking for new festival forwards" "$out/logcat.txt"; then fail "The check failed."; fi
echo "Good: one notice, with the right count, while the app was closed."
