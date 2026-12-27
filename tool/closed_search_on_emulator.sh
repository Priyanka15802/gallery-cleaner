#!/usr/bin/env bash
# Lets a half-finished search of the drawn test gallery finish on a connected
# emulator while engine_lab is closed and the phone charges, and makes sure that
# nothing runs after "Stop". Also that the person gets one notice at the end if
# they asked for it, after a restart of Android too, and none while they look at
# the app. Then makes the phone warm, hot and nearly empty, and
# makes sure that the search slows down, rests and goes on by itself. Uses the release build of engine_lab. It deletes the
# app's data, so it refuses to run on a real phone. Needs an emulator image that
# allows root.
# Usage: closed_search_on_emulator.sh <engine_lab.apk>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
app=app.shuddhify.engine_lab
job=21323 # JOB in LaterSearch.kt
data="/data/user/0/$app"
out="out/closed"
log="$out/run.txt"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/screen.png" || true
  adb shell dumpsys jobscheduler >"$out/jobs.txt" || true
  adb shell cat /sdcard/screen.xml 2>/dev/null | grep -oE '(text|content-desc)="[^"]+"' | head -40 || true
  adb shell dumpsys battery || true
  adb shell dumpsys thermalservice | head -5 || true
  grep -aE "HARD_RUN|FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter|FinishSearch|Start proc.*engine_lab|Killing.*engine_lab" "$out/logcat.txt" | tail -60 | cut -c1-300 || true
  grep -a -A25 "FinishSearchService" "$out/jobs.txt" | head -80 || true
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
# Android may start the app's process anew right away, without a screen, for a job
# of ML Kit's. So this closes it again until it stays closed.
is_closed() {
  [ -z "$(adb shell pidof "$app" | tr -d '\r' || true)" ] && return 0
  adb shell am kill "$app"
  return 1
}
# Never before the app has made it: sqlite3 would make an empty one that belongs to
# root, and the app could not open it.
db() { adb shell "[ ! -s $data/no_backup/scan.db ] || sqlite3 $data/no_backup/scan.db '$1'" 2>/dev/null | tr -d '\r'; }
# How many images are read. Empty while the app is just writing.
count() { db 'SELECT count(*) FROM images WHERE finished = 1' || true; }
has_read() { [ "$(count)" -ge "$1" ] 2>/dev/null; }
is_planned() { adb shell dumpsys jobscheduler "$app" | grep "JOB #u.*FinishSearchService" >/dev/null; }
is_not_planned() { ! is_planned; }
is_charging() { adb shell cmd jobscheduler get-battery-charging 2>/dev/null | tr -d '\r' || true; }
# Right after Android has started it can miss the plug, and would then wait for
# it for good. So this plugs the phone in again until Android has seen it.
plugged_in() {
  adb shell "dumpsys battery set ac 1; dumpsys battery set level 100"
  sleep 1
  [ "$(is_charging)" != false ] && return 0
  sleep 5
  [ "$(is_charging)" != false ] && return 0
  unplug
  return 1
}
charge() {
  wait_for "Android to see the charger" 90 plugged_in
  echo "Android says it charges: $(is_charging)"
}
unplug() { adb shell dumpsys battery unplug; }
# Android's own numbers: 0 is cool, 1 light, 3 severe.
heat() { adb shell cmd thermalservice override-status "$1"; }
pace_is() { said && [ "$(grep -a '^pace ' "$log" | tail -1)" = "pace $1" ]; }
# Asks again while the app is just writing.
count_now() {
  local now=""
  until [ -n "$now" ]; do now="$(count)"; done
  echo "$now"
}
# How many images it reads in 30 seconds.
speed() {
  local before
  before="$(count_now)"
  sleep 30
  echo $(($(count_now) - before))
}
# rests <why>: the images that were open may still be saved, then nothing more.
rests() {
  local before
  sleep 8
  before="$(count_now)"
  sleep 20
  [ "$(count_now)" = "$before" ] || fail "It goes on reading: $1."
  echo "It rests at $before: $1"
}
goes_on() { wait_for "the search to go on: $1" 120 has_read $(($(count_now) + 10)); }
# Has Android start the job now, as if its time had come.
run_job() { adb shell cmd jobscheduler run -f "$app" "$job" || true; }

open_app() {
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  wait_for "the app to open" 60 is_new_run
  last_run="$(head -1 "$log")"
}
close_app() {
  adb shell input keyevent KEYCODE_HOME
  sleep 3
  adb shell am kill "$app"
  wait_for "the app to close" 60 is_closed
}
allow() {
  adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
    || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
  adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS 2>/dev/null || true
}
forbid() {
  adb shell pm revoke "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
    || adb shell pm revoke "$app" android.permission.READ_EXTERNAL_STORAGE
}
no_screen() {
  if adb shell dumpsys activity activities | grep -iE "ResumedActivity.*$app"; then
    fail "A screen of the app is open."
  fi
}
notices() { adb shell dumpsys notification --noredact | grep -c "NotificationRecord.*pkg=$app" || true; }
has_notice() { [ "$(notices)" -ge 1 ]; }
has_no_notice() { [ "$(notices)" = 0 ]; }
# has_right_notice <name>: just one, on its own quiet channel, with the count.
has_right_notice() {
  local file="$out/notice-$1.txt" picked
  picked="$(db 'SELECT count(*) FROM images WHERE ticked = 1')"
  [ "$(notices)" = 1 ] || fail "It should be one notice: $1."
  adb shell dumpsys notification --noredact | grep -A60 "NotificationRecord.*pkg=$app" >"$file" || true
  grep -E "android.(title|text)=" "$file" | sort -u
  grep -q "channel=search_finished" "$file" || fail "The notice has no channel of its own: $1."
  grep -q "picked for you to check: $picked\." "$file" || fail "The notice does not say $picked: $1."
  adb shell cmd statusbar expand-notifications && sleep 2
  adb exec-out screencap -p >"$out/notice-$1.png"
  adb shell cmd statusbar collapse
}
# Starts everything above Android's kernel anew. What Android knows about jobs
# and notices is then only what it had written down.
restart_android() {
  local bucket
  # A phone writes down how often each app is used before it goes off. Without
  # that, Android takes the app for one that nobody has ever opened, and gives its
  # job no second turn after the first eight minutes.
  adb shell dumpsys usagestats flush >/dev/null
  adb shell setprop sys.boot_completed 0
  adb shell stop
  sleep 3
  adb shell start
  wait_for "Android to start again" 300 has_booted
  adb shell cmd jobscheduler monitor-battery on || true
  unplug
  adb shell input keyevent KEYCODE_WAKEUP
  adb shell wm dismiss-keyguard || true
  wait_for "the phone to list the images again" 180 listed
  # 10 is active, 50 never used.
  bucket="$(adb shell am get-standby-bucket "$app" | tr -d '\r')"
  echo "Android's bucket for the app: $bucket"
  if [ "$bucket" -ge 40 ]; then
    echo "::warning::Android has forgotten that the app was used, so the script says it again."
    adb shell am set-standby-bucket "$app" active
  fi
}
has_booted() { [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = 1 ]; }
# As if newly installed. With "tell", the person taps "Tell me when it's done"
# in every search.
prepare() {
  local owner
  adb shell pm clear "$app" >/dev/null
  owner="$(adb shell stat -c %u "$data" | tr -d '\r')"
  adb shell "mkdir -p $data/files; echo ${1:-yes} > $data/files/hard-run.txt; chown -R $owner:$owner $data/files; restorecon -R $data/files"
  allow
}
is_searching() { adb shell dumpsys activity services "$app" | grep "ServiceRecord.*FinishSearchService" >/dev/null; }
# Nobody searches for a minute. Android may still start the app's process for
# something else, so the log says for what.
stays_closed() {
  local before end=$((SECONDS + 60))
  before="$(count)"
  while [ "$SECONDS" -lt "$end" ]; do
    if is_searching; then fail "A search runs $1."; fi
    sleep 3
  done
  [ "$(count)" = "$before" ] || fail "Images were read $1."
  adb logcat -d | grep -a "Start proc.*$app" | tail -3 | cut -c1-250 || true
}
no_crash() {
  adb logcat -d >"$out/logcat-$1.txt"
  if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat-$1.txt" | grep -aq "$app"; then
    fail "The app crashed: $1."
  fi
  if grep -aqE "HARD_RUN error|while finishing a search|while scanning the gallery|while telling that|while noting that" "$out/logcat-$1.txt"; then
    fail "The engine threw an error: $1."
  fi
}

adb install -r "$apk" >/dev/null
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
# Otherwise the job scheduler does not see that this script plugs the phone in.
adb shell cmd jobscheduler monitor-battery on || true
last_run=""
adb shell settings put system screen_off_timeout 2147483647
unplug
prepare tell
total="$(($(wc -l <testdata/labels.csv) - 1))"
copy() { adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1; }
listed() { [ "$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)" -ge "$total" ]; }
wait_for "copying the images" 120 copy
list_images
wait_for "the phone to list them" 180 listed

echo "== Before the first search"
is_not_planned || fail "A search is planned before the person has started one."

echo "== Closed halfway, not charging"
open_app
wait_for "the first images" 300 has_read 130
has_said '^notice now on' || fail "The notice does not wait."
is_planned || fail "The rest of the search is not planned."
close_app
stays_closed "without a charger"
half="$(count)"
echo "$half of $total are read"
[ "$half" -lt $((total - 200)) ] || fail "Too little is left to try the rest."

echo "== Charging, and the app stays closed"
charge
start=$SECONDS
until has_read $((half + 10)); do
  if [ $((SECONDS - start)) -ge 180 ]; then
    echo "::warning::Android did not start the job by itself within 3 minutes, so the script asks for it."
    run_job
    wait_for "the search to go on" 120 has_read $((half + 10))
  fi
  sleep 3
done
echo "It goes on after $((SECONDS - start)) s"
no_screen

echo "== Android stops the job"
adb shell cmd jobscheduler timeout "$app" "$job"
sleep 8
before="$(count)"
sleep 10
[ "$(count)" = "$before" ] || fail "It goes on after Android stopped it."
is_planned || fail "Android's stop has ended the search for good."
run_job
wait_for "the search to go on" 120 has_read $((before + 10))

echo "== The person opens the app meanwhile"
open_app
wait_for "the app's own search" 60 has_said '^(copies|reading) '
has_said '^notice before on' || fail "The app no longer knows that a notice waits."
first="$(grep -aE '^(copies|reading) ' "$log" | head -1 | cut -d' ' -f2)"
echo "The app goes on from $first"
[ "$first" -ge "$before" ] || fail "It started again from the beginning."
no_crash opened

echo "== The person opens another app"
adb shell input keyevent KEYCODE_HOME
now="$(count)"
wait_for "the app's own search to go on" 120 has_read $((${now:-$first} + 40))
unplug
sleep 5
adb shell am kill "$app"
wait_for "the app to close" 60 is_closed
before="$(count)"

echo "== Android starts again"
has_no_notice || fail "It told the person something before the end."
restart_android
is_closed || wait_for "the app to stay closed" 60 is_closed

echo "== To the end, from $before"
charge
sleep 2
is_planned || fail "The rest of the search is not planned any more."
run_job
start=$SECONDS
finished() { [ "$(db 'SELECT count(*) FROM images WHERE finished = 0')" = 0 ] && is_not_planned; }
last="" moved=$SECONDS
while ! finished; do
  now="$(count)"
  if [ -n "$now" ] && [ "$now" != "$last" ]; then last="$now" moved=$SECONDS; fi
  # Android waits 10 minutes before it tries a stopped job again.
  [ $((SECONDS - moved)) -lt 240 ] || fail "The search stands still at $last of $total."
  [ $((SECONDS - start)) -lt 1800 ] || fail "The search did not end: $last of $total."
  sleep 10
done
echo "All $(count) of $total are read, after $((SECONDS - start)) s"
[ "$(count)" = "$total" ] || fail "Not every image was read."
[ "$(db 'SELECT count(*) FROM bin')" = 0 ] || fail "Something was moved."
wait_for "the notice" 30 has_notice
has_right_notice closed
no_screen
ticked="$(db 'SELECT count(*) FROM images WHERE ticked = 1')"
unplug
adb shell am force-stop "$app"
open_app
wait_for "the app's own search" 300 has_said '^ended done'
tail -2 "$log"
has_said '^notice after off' || fail "The notice still waits after the end."
sleep 3
has_no_notice || fail "It tells a person who looks at the app."
[ "$(db 'SELECT count(*) FROM images WHERE ticked = 1')" = "$ticked" ] || fail "The app picks other images."
no_crash finished

echo "== The search ends behind another app"
charge
adb shell am force-stop "$app"
adb shell "sqlite3 $data/no_backup/scan.db 'UPDATE images SET finished = 0, tries = 0 WHERE id IN (SELECT id FROM images WHERE finished = 1 LIMIT 40)'"
adb shell "chown -R \$(stat -c %u:%g $data/files) $data/no_backup; restorecon -R $data/no_backup"
open_app
wait_for "the search to wait for its end" 60 has_said '^notice now on'
adb shell input keyevent KEYCODE_HOME
has_no_notice || fail "It told the person before the end."
wait_for "the end of the app's own search" 300 has_said '^ended done'
wait_for "the notice" 30 has_notice
has_right_notice behind
# The list closed a moment ago, and a slow machine can miss that it should open again.
tap_notice() {
  adb shell cmd statusbar expand-notifications
  sleep 3
  press "Your search is done"
}
wait_for "a tap on the notice" 90 tap_notice
is_open() { adb shell dumpsys activity activities | grep -iE "ResumedActivity.*$app" >/dev/null; }
wait_for "the tap to open the app" 30 is_open
wait_for "the notice to be gone" 30 has_no_notice
unplug

echo "== After Stop"
prepare tell
charge
open_app
wait_for "the first images" 300 has_read 100
adb shell input swipe 300 600 300 600 1500
wait_for "the search to stop" 60 has_said '^ended cancelled'
is_not_planned || fail "The search is still planned after Stop."
close_app
stays_closed "after Stop"
has_no_notice || fail "It told the person about a search that they had stopped."

echo "== Without permission"
prepare
open_app
wait_for "the first images" 300 has_read 100
unplug
sleep 3
close_app
forbid
before="$(count)"
is_planned || fail "The rest of the search is not planned."
charge
sleep 2
run_job
wait_for "the job to end for good" 120 is_not_planned
[ "$(count)" = "$before" ] || fail "It read images without permission."

echo "== A warm phone"
prepare
charge
heat 0
open_app
wait_for "the first images" 300 has_read 60
pace_is full || fail "It does not run at full speed on a cool phone."
cool="$(speed)"
heat 1
wait_for "the search to slow down" 30 pace_is gentle
warm="$(speed)"
echo "Images in 30 s: $cool on a cool phone, $warm on a warm one"
[ "$warm" -gt 0 ] || fail "It stands still on a warm phone."
[ "$warm" -lt "$cool" ] || fail "It is no slower on a warm phone."

echo "== A hot phone"
heat 3
wait_for "the search to rest" 30 pace_is tooHot
rests "the phone is hot"
heat 0
goes_on "the phone has cooled down"
pace_is full || fail "It does not go back to full speed."

echo "== A low battery"
unplug
adb shell dumpsys battery set level 14
wait_for "the search to rest" 30 pace_is batteryLow
rests "the battery is low"
adb shell dumpsys battery set ac 1
goes_on "the phone charges"

echo "== Closed while it rests"
unplug
wait_for "the search to rest" 30 pace_is batteryLow
rests "the battery is low again"
before="$(count_now)"
is_planned || fail "The rest of the search is not planned."
close_app
heat 3
charge
sleep 2
run_job
sleep 10
if is_searching; then echo "The job runs."; else echo "Android itself holds the job back on a hot phone."; fi
rests "the phone is hot, and the app closed"
[ "$(count_now)" = "$before" ] || fail "It has read images on a hot phone."
is_planned || is_searching || fail "The rest of the search is lost."
heat 0
sleep 5
is_searching || run_job
goes_on "the phone has cooled down, and the app is closed"
no_screen
no_crash end
adb shell cmd thermalservice reset
echo "Good: the search was finished with the app closed, the person was told once, nothing ran after Stop, and it spared a warm and a nearly empty phone."
