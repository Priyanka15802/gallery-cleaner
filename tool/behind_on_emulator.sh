#!/usr/bin/env bash
# Lets a search of 3,000 images go on behind other apps on a connected emulator, without a
# charger, with a dark screen and with Android asleep (Doze). Then taps Stop in the
# notification, lets the search rest, closes the app, forbids notices, kills the app and lets
# Android's time run out. Uses a release build of engine_lab that was made with
# `-P searchBehind=true`, or the real app out of a bundle for Google Play. It deletes the
# app's data, so it refuses to run on a real phone.
# Needs an emulator image that allows root, and Pillow for drawing.
# Usage: behind_on_emulator.sh <engine_lab.apk | bundle.aab>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk or bundle missing}"
words() { python3 tool/app_screen.py say apps/app/lib/l10n/app_en.arb "$@"; }
if [[ "$apk" == *.aab ]]; then
  real=yes
  app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
  title="$(words scanLooking)"
else
  real=''
  app=app.shuddhify.engine_lab
  title="Looking for forwards"
fi
data="/data/user/0/$app"
out="out/behind"
log="$out/run.txt"
count=3000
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
  # Whether the app is busy, waits or stands still.
  adb shell 'for task in /proc/$(pidof '"$app"')/task/*; do
    echo "$(cat $task/comm), $(cat $task/wchan), $(grep State $task/status)"; done' | sort | uniq -c | tee "$out/threads.txt" || true
  adb shell 'debuggerd -b $(pidof '"$app"')' >"$out/traces.txt" 2>&1 || true
  adb shell dumpsys power >"$out/power.txt" || true
  adb shell dumpsys notification --noredact >"$out/notifications.txt" || true
  adb shell cat /sdcard/screen.xml 2>/dev/null | grep -oE '(text|content-desc)="[^"]+"' | head -40 || true
  grep -aE "HARD_RUN|FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter|SearchBehind|ForegroundService|Killing.*$app|Start proc.*$app" "$out/logcat.txt" | tail -60 | cut -c1-300 || true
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
# shellcheck source=tool/by_buttons.sh
source tool/by_buttons.sh

# What the app has said since it was last opened.
said() {
  adb logcat -d -s flutter 2>/dev/null | tr -d '\r' | sed -n 's/.*HARD_RUN //p' \
    | awk '/^start / { text = "" } { text = text $0 "\n" } END { printf "%s", text }' >"$log" || true
}
is_new_run() { said && grep -qE '^start ' "$log" && [ "$(head -1 "$log")" != "$last_run" ]; }
has_said() { said && grep -aqE "$1" "$log"; }
# What Engine Lab writes into the log, the real app shows on its screen.
hears_of_stop() {
  if [ -n "$real" ]; then shows "$(words scanStopped)"; else has_said '^ended cancelled'; fi
}
has_ended() { if [ -n "$real" ]; then is_not_behind; else has_said '^ended '; fi; }
# Never before the app has made it: sqlite3 would make an empty one that belongs to
# root, and the app could not open it.
db() { adb shell "[ ! -s $data/no_backup/scan.db ] || sqlite3 $data/no_backup/scan.db '$1'" 2>/dev/null | tr -d '\r'; }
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
is_searching() { shows "$(words scanBehind)"; }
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
# After it was closed, the app begins with its first screen. True once Start is tapped and
# it shows the search or that it was stopped.
is_past_welcome() {
  look || return 1
  if on_screen find "$(words welcomeButton)" >/dev/null; then
    tap_it find "$(words welcomeButton)" || true
    return 1
  fi
  on_screen find "$(words scanBehind)" >/dev/null || on_screen find "$(words scanStopped)" >/dev/null
}
open_app() {
  if [ -n "$real" ]; then
    start_app
    wait_for "the app to open" 90 is_past_welcome
    return
  fi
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
  # Only then may the app say that other apps can be used.
  [ -z "$real" ] || wait_for "the line about other apps" 60 is_searching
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

if [ -n "$real" ]; then bash tool/install_bundle.sh "$apk"; else adb install -r "$apk" >/dev/null; fi
bash tool/adb_root.sh
if [ -n "$real" ]; then
  # A size that is common on phones in India. What is read here stands at the top.
  adb shell wm size 720x1600
  adb shell wm density 320
fi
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

echo "== A tap on the notification, and Stop"
prepare
allow_notices
is_not_behind || fail "It runs before the person has started a search."
begin
adb shell input keyevent KEYCODE_HOME
wait_for "the notification" 30 has_notice
shown() {
  adb shell cmd statusbar expand-notifications
  sleep 3
}
tap_title() { shown && press "$title"; }
wait_for "a tap on the notification" 90 tap_title
wait_for "the tap to open the app" 30 is_open
adb shell input keyevent KEYCODE_HOME
goes_on "after the tap"
shown
adb exec-out screencap -p >"$out/notification.png"
notices >"$out/notification.txt"
# A slow machine can miss that the list should open, and Android may show only the first line.
tap_stop() { shown && { press "Stop" || { press "Expand" && sleep 1 && press "Stop"; }; }; }
# The list can move between the look and the tap. Then the tap lands beside the button, and a
# person would tap again. A Stop that arrives ends the service at once.
stop_works() {
  # The last tap may only have been slow.
  [ "$taps" = 0 ] || ! is_not_behind || return 0
  tap_stop || return 1
  taps=$((taps + 1))
  sleep 5
  is_not_behind
}
stop_in_notice() {
  taps=0
  wait_for "Stop in the notification to end the service" 120 stop_works
  [ "$taps" = 1 ] || echo "::notice::Stop needed $taps taps."
  adb shell cmd statusbar collapse
}
stop_in_notice
[ -z "$real" ] || start_app
wait_for "the search to stop" 60 hears_of_stop
wait_for "the service to end" 30 is_not_behind
wait_for "the notification to go" 30 has_no_notice
if is_planned; then fail "The search is still planned after Stop."; fi
stands_still "after Stop" 30
no_crash stop

echo "== It rests"
prepare
allow_notices
begin
leave
adb shell dumpsys battery set level 14
wait_for "the phone to be allowed to sleep" 60 is_not_awake
stands_still "the battery is low" 15
is_behind || fail "The rest has ended the service."
adb shell dumpsys alarm | grep "$app.*\|look again" | head -3 || true
adb shell dumpsys battery set level 80
# Android itself sends this when somebody plugs the phone in. Only root may act it out.
adb shell am broadcast -a android.intent.action.ACTION_POWER_CONNECTED >/dev/null
goes_on "the battery is full enough"
wait_for "the phone to be kept awake again" 30 is_awake

echo "== The app is swiped away"
wake
swipe_away
is_behind || fail "The service has ended with the app's screen."
goes_on "the app was swiped away"
is_closed || fail "A screen of the app is open."
has_notice || fail "The notification is gone."
stop_in_notice
if is_planned; then fail "The search is still planned after Stop."; fi
stands_still "after Stop without the app" 20

echo "== The app is opened again"
open_app
wait_for "the app to hear of the Stop" 60 hears_of_stop
stands_still "until the person goes on" 10
if [ -n "$real" ]; then
  tap "$(words scanContinue)"
  wait_for "the search to begin again" 60 is_searching
else
  adb shell input tap 300 600
  wait_for "the search to begin again" 30 is_new_run
  last_run="$(head -1 "$log")"
fi
goes_on "the app is open again"
wait_for "the service" 30 is_behind
swipe_away
goes_on "swiped away once more"
before="$(count_now)"
open_app
if [ -n "$real" ]; then
  wait_for "the app's own search" 60 is_searching
else
  wait_for "the app's own search" 60 has_said '^(copies|reading) '
fi
[ "$(count_now)" -ge "$before" ] || fail "It started again from the beginning."
goes_on "the app has taken over"
wait_for "the service" 30 is_behind
no_crash closed

echo "== Android ends the app"
leave
adb shell kill -9 "$(pid)"
sleep 30
is_not_behind || fail "It started again without a tap."
is_planned || fail "The rest is not planned for the charger."

if [ "$api" -ge 33 ]; then
  echo "== Notices are not allowed"
  prepare
  begin
  leave
  goes_on "without the permission for notices"
  is_behind || fail "The service has ended."
  if has_notice; then echo "Android keeps the notification and does not show it:"; else echo "There is no notification."; fi
  notices | grep -m3 -E "importance|suppress" || true
  wake
  shown
  adb exec-out screencap -p >"$out/not-allowed.png"
  if press "$title"; then fail "The notification is shown without permission."; fi
  adb shell cmd statusbar expand-settings
  sleep 3
  adb exec-out screencap -p >"$out/not-allowed-active-apps.png"
  adb shell cmd statusbar collapse
fi

if [ "$api" -ge 35 ]; then
  echo "== Android's time is over"
  adb shell device_config put activity_manager data_sync_fgs_timeout_duration 60000
  prepare
  allow_notices
  begin
  leave
  wait_for "Android to end the service" 180 is_not_behind
  adb shell device_config delete activity_manager data_sync_fgs_timeout_duration
  sleep 15
  is_planned || fail "The rest is not planned for the charger."
  no_crash timeout
  [ -n "$(pid)" ] || echo "Android has closed the app since."
fi
echo "== $count images, no charger, a dark screen"
prepare
allow_notices
begin
wait_for "the notification" 30 has_notice
before="$(pid)"
leave
is_awake || fail "Nothing keeps the phone awake."
start=$SECONDS first="$(count_now)" next=$SECONDS last="" moved=$SECONDS
echo "Left at $first of $count"
while ! has_ended; do
  now="$(read_now)"
  if [ -n "$now" ] && [ "$now" != "$last" ]; then last="$now" moved=$SECONDS; fi
  [ $((SECONDS - moved)) -lt 180 ] || fail "The search stands still at $last of $count."
  [ $((SECONDS - start)) -lt 2700 ] || fail "The search did not end: $last of $count."
  if [ "$SECONDS" -ge "$next" ]; then
    echo "$((SECONDS - start)) s: $last, $(notices | grep -m1 "android.text=" | tr -d '\r' | xargs || true)"
    next=$((SECONDS + 120))
  fi
  sleep 5
done
if [ -n "$real" ]; then
  wake
  start_app
  wait_for "the app to say that it is done" 60 shows "$(words scanNothingMoves)"
else
  has_said '^ended done' || fail "The search did not end as done."
fi
[ "$(count_now)" = "$count" ] || fail "Not every image was read."
[ "$before" = "$(pid)" ] || fail "The app was closed meanwhile."
echo "All $count are read, $((count - first)) of them behind other apps in $((SECONDS - start)) s"
wait_for "the service to end with the search" 30 is_not_behind
wait_for "the notification to go" 30 has_no_notice
is_not_awake || fail "It keeps the phone awake after the end."
if is_planned; then fail "The search is still planned after its end."; fi
no_crash end

no_crash last
wake
echo "Good: $count images were searched behind other apps with a dark screen, Stop stops, and nothing starts without a tap."
