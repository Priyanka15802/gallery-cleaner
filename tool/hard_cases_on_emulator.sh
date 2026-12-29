#!/usr/bin/env bash
# Makes life hard for a scan on a connected emulator with the release build of
# engine_lab. Fills the phone, takes the permission away and deletes images, so
# it refuses to run on a real phone. Needs an emulator image that allows root.
# Usage: hard_cases_on_emulator.sh <engine_lab.apk> cases   the drawn test gallery
#        hard_cases_on_emulator.sh <engine_lab.apk> many    50,000 small images
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
part="${2:?cases or many}"
app=app.shuddhify.engine_lab
data="/data/user/0/$app"
out="out/hard"
log="$out/run.txt"
chats="Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/screen.png" || true
  adb shell df /data || true
  grep -aE "HARD_RUN|FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter" "$out/logcat.txt" | tail -60 | cut -c1-300 || true
  exit 1
}

# What the app has said since it was last opened or tapped. Emptying the system log
# would not do: on Android 11 old lines sometimes stay.
said() {
  adb logcat -d -s flutter 2>/dev/null | tr -d '\r' | sed -n 's/.*HARD_RUN //p' \
    | awk '/^start / { text = "" } { text = text $0 "\n" } END { printf "%s", text }' >"$log" || true
}
is_new_run() { said && grep -qE '^start ' "$log" && [ "$(head -1 "$log")" != "$last_run" ]; }
has_said() { said && grep -aqE "$1" "$log"; }
done_now() { said; grep -aE '^(copies|reading) ' "$log" | tail -1 | cut -d' ' -f2; }
has_read() { [ "$(done_now || echo 0)" -ge "$1" ] 2>/dev/null; }
pid_now() { adb shell pidof "$app" | tr -d '\r' || true; }
is_closed() { [ -z "$(pid_now)" ]; }
same_app() { [ "$(pid_now)" = "$pid" ] || fail "The app stopped or restarted: $1."; }
# Never before the app has made it: sqlite3 would make an empty one that belongs to
# root, and the app could not open it.
db() { adb shell "[ ! -s $data/no_backup/scan.db ] || sqlite3 $data/no_backup/scan.db '$1'" | tr -d '\r'; }

# wait_for <what> <seconds> <command...>
wait_for() {
  local what="$1" end=$((SECONDS + $2))
  shift 2
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || fail "Waited in vain: $what."
    sleep 1
  done
}

no_crash() {
  adb logcat -d >"$out/logcat-$1.txt"
  if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat-$1.txt" | grep -aq "$app"; then
    fail "The app crashed: $1."
  fi
  if grep -aq "HARD_RUN error" "$out/logcat-$1.txt"; then fail "The engine threw an error: $1."; fi
}

# Opens the app, which starts to scan.
open_app() {
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  wait_for "the app to open" 60 is_new_run
  last_run="$(head -1 "$log")"
  pid="$(pid_now)"
}

# Scans once more in the app that is open.
tap() {
  adb shell input tap 300 600
  wait_for "the next scan" 30 is_new_run
  last_run="$(head -1 "$log")"
}

allow() {
  adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
    || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
}
forbid() {
  adb shell pm revoke "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
    || adb shell pm revoke "$app" android.permission.READ_EXTERNAL_STORAGE
}

listed() { adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true; }
all_listed() { [ "$(listed)" -ge "$1" ]; }
rescan() { adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null; }

copy_gallery() { adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1; }

adb install -r "$apk" >/dev/null
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
last_run=""
owner="$(adb shell stat -c %u "$data" | tr -d '\r')"
adb shell "mkdir -p $data/files; echo yes > $data/files/hard-run.txt; chown -R $owner:$owner $data/files; restorecon -R $data/files"
allow

if [ "$part" = many ]; then
  count=50000
  echo "== $count images"
  python3 tool/many_images.py "$out/many.tar" "$count"
  wait_for "the phone's storage" 60 adb shell mkdir -p "'/sdcard/$chats'"
  adb push "$out/many.tar" /data/local/tmp/many.tar | tail -1
  rm "$out/many.tar"
  adb shell "cd '/data/media/0/$chats' && tar -xf /data/local/tmp/many.tar && rm /data/local/tmp/many.tar && restorecon -R ."
  start=$SECONDS
  rescan
  wait_for "the phone to list them" 1200 all_listed "$count"
  echo "Listed by the phone after $((SECONDS - start)) s"

  start=$SECONDS
  open_app
  most=0
  next=0
  # Machines differ, and a time limit alone does not show that the search became slower.
  a_minute() { echo "$((${1:-0} * 60 / (SECONDS - start + 1))) images a minute"; }
  while ! has_said '^ended '; do
    same_app "with $count images"
    [ $((SECONDS - start)) -lt 3000 ] \
      || fail "The scan did not end in time: $(a_minute "$(done_now)")."
    used="$(adb shell dumpsys meminfo "$app" | grep -oE 'TOTAL PSS: +[0-9]+' | grep -oE '[0-9]+' || echo 0)"
    [ "$used" -le "$most" ] || most="$used"
    if [ "$SECONDS" -ge "$next" ]; then
      echo "$((SECONDS - start)) s: $(tail -1 "$log"), $((used / 1024)) MB"
      next=$((SECONDS + 60))
    fi
    sleep 5
  done
  echo "The scan took $((SECONDS - start)) s, $(a_minute "$count"), and at most $((most / 1024)) MB"
  grep -a '^space ' "$log"
  tail -1 "$log"
  has_said "^space while searching: $count images" || fail "Not every image had its place when the list was complete."
  has_said "^done $count of $count" || fail "Not every image was counted."
  has_said '^ended done' || fail "The scan did not finish."
  [ "$(db 'SELECT count(*) FROM images WHERE finished = 1')" = "$count" ] || fail "Some images were left out."
  no_crash many
  echo "Good: $count images."
  exit 0
fi

echo "== No images at all"
open_app
wait_for "the scan to end" 60 has_said '^ended done, 0 on the shelves, 0 in the bin'
has_said '^done 0 of 0' || fail "It should have found nothing."
no_crash empty

total="$(($(wc -l <testdata/labels.csv) - 1))"
# Shortly after starting, the phone's storage still refuses new files.
wait_for "copying the images" 120 copy_gallery
rescan
wait_for "the phone to list them" 180 all_listed "$total"

echo "== Turning the phone, $total images"
tap
wait_for "the first images" 120 has_read 8
adb shell settings put system accelerometer_rotation 0
for turn in 1 0 3 0; do
  before="$(done_now)"
  adb shell settings put system user_rotation "$turn"
  wait_for "the scan to go on" 60 has_read $((before + 1))
  same_app "turning"
done
no_crash turning

echo "== A phone call"
adb emu gsm call 5550100 >/dev/null
is_call() { adb shell dumpsys telephony.registry | grep -q "mCallState=$1"; }
wait_for "the phone to ring" 30 is_call 1
sleep 2
# A busy emulator can lose the key while the call screen is still opening, so
# press it again for as long as the phone rings. Some emulators never hear it. The
# call is what matters here, so then the emulator's own modem takes it.
rings=0
by_modem=""
lost=""
rang=$SECONDS
answered() {
  is_call 2 && return
  # Not ringing and not answered: the phone has lost the call. The emulator's modem can
  # still hold it, and then a new one never rings. So the old one ends first, and the
  # new one gets time to ring.
  if is_call 0; then
    echo "The call is gone after $((SECONDS - rang)) s. The modem says:"
    adb emu gsm list || true
    if [ -z "$lost" ]; then
      lost=yes
      adb logcat -d -b all | grep -aE "FATAL|ANR in|Process com.android.(phone|server.telecom).*died|Telecom.*(disconnect|DISCONNECTED|REJECT|MISSED)" | tail -20 | cut -c1-200 || true
    fi
    adb emu gsm cancel 5550100 >/dev/null || true
    sleep 2
    adb emu gsm call 5550100
    for _ in 1 2 3 4 5 6 7 8 9 10; do is_call 0 || break; sleep 1; done
    rings=0
    rang=$SECONDS
  fi
  if is_call 1; then
    rings=$((rings + 1))
    # On a slow machine one press can take five seconds or more.
    if [ "$rings" -le 8 ] && [ $((SECONDS - rang)) -lt 25 ]; then
      adb shell input keyevent KEYCODE_CALL
    else
      if [ -z "$by_modem" ]; then
        by_modem=yes
        echo "The key does not answer the call, so the modem does. What the phone says:"
        adb shell dumpsys telecom | grep -aE "RINGING|SET_|INPUT_KEY|isRinging|mForegroundCall" | tail -20 | cut -c1-200 || true
        adb shell dumpsys window | grep -aE "mCurrentFocus|mFocusedApp|mAwake" | cut -c1-200 || true
      fi
      adb emu gsm accept 5550100 >/dev/null
    fi
  fi
  return 1
}
wait_for "the call to start" 120 answered
before="$(done_now)"
sleep 8
echo "During the call it went from $before to $(done_now)"
adb emu gsm cancel 5550100 >/dev/null
wait_for "the call to end" 30 is_call 0
same_app "a call"
adb shell am start -W -n "$app/.MainActivity" >/dev/null
wait_for "the scan to go on" 60 has_read $((before + 1))
same_app "after a call"
no_crash call

# While the phone charges, a search goes on after the app was closed. That has a
# script of its own, closed_search_on_emulator.sh, so here it must not happen.
# Only for a moment, because the screen stays on only while the phone charges.
unplug() { adb shell dumpsys battery unplug && sleep 3; }
charge() { adb shell dumpsys battery reset; }

# goes_on <done before>: the app was closed and opens again.
goes_on() {
  open_app
  charge
  # Two groups of eight may have been on their way when it closed.
  wait_for "the scan to go on where it was" 120 has_read $(($1 - 16))
  echo "It had read $1, and went on from $(grep -aE '^(copies|reading) ' "$log" | head -1)"
  first="$(grep -aE '^(copies|reading) ' "$log" | head -1 | cut -d' ' -f2)"
  [ "$first" -ge $(($1 - 16)) ] || fail "It started again from the beginning."
}

echo "== Little memory"
adb shell am send-trim-memory "$app" RUNNING_CRITICAL || true
sleep 2
same_app "asked to use less memory"
adb shell settings put global always_finish_activities 1
adb shell input keyevent KEYCODE_HOME
sleep 5
no_crash screen-closed
adb shell settings put global always_finish_activities 0
unplug
before="$(done_now)"
# Android takes only an app that is doing nothing, and says nothing when it does
# not. On a slow machine the search on the charger may still be ending, so ask
# again.
closes() {
  is_closed && return
  adb shell am kill "$app"
  sleep 1
  is_closed
}
wait_for "the phone to close the app" 30 closes
goes_on "$before"
no_crash memory

echo "== The permission is taken away"
wait_for "a few more images" 60 has_read $(($(done_now) + 8))
unplug
before="$(done_now)"
forbid
wait_for "the phone to close the app" 30 is_closed
no_crash revoked
open_app
wait_for "the scan to end" 60 has_said '^ended failed'
grep -a '^ended' "$log"
if grep -aq 'ended failed, 0 on' "$log"; then fail "What was found is gone."; fi
same_app "without permission"
no_crash forbidden
allow
adb shell am force-stop "$app"
goes_on "$before"

echo "== Full storage"
# As the app, because the system keeps some room for itself.
fill() {
  adb shell "su $owner sh -c '
    cd $data/files
    free=\$(df -k . | tail -1 | tr -s \" \" | cut -d\" \" -f4)
    [ \$free -lt 1000 ] || fallocate -l \$((free * 1024 - 500000)) fill-\$RANDOM\$RANDOM
    for size in 65536 4096 512; do dd if=/dev/zero bs=\$size of=fill-\$RANDOM\$RANDOM; done
  ' >/dev/null 2>&1" || true
}
full_and_ended() {
  has_said "$1" && return 0
  # The system may have made some room meanwhile.
  fill
  false
}
fill
adb shell df "$data"
wait_for "the scan to end" 120 full_and_ended '^ended failed'
grep -a '^ended' "$log"
adb logcat -d -s flutter | grep -aiE "exception|no space|full" | tail -3 | cut -c1-250 || true
same_app "a full phone"
for _ in 1 2 3 4; do
  tap
  fill
  wait_for "the scan to end again" 60 full_and_ended '^ended failed'
  same_app "a full phone"
done
adb shell am force-stop "$app"
open_app
wait_for "a new start to end" 60 full_and_ended '^ended failed'
if grep -aq 'ended failed, 0 on' "$log"; then fail "What was found cannot be seen."; fi
adb exec-out screencap -p >"$out/full.png"
no_crash full

echo "== There is room again"
adb shell "rm -f $data/files/fill-*"
tap
wait_for "the scan to end" 1500 has_said '^ended '
same_app "until the end"
tail -2 "$log"
has_said "^done $total of $total" || fail "The scan did not finish."
left="$(db 'SELECT count(*) FROM images WHERE finished = 0')"
[ "$left" = 0 ] || fail "$left images were left out."
no_crash end

echo "== A while after the search"
# The models are given back when nobody has used them for a minute (WhenIdle in Models.kt).
in_use() { adb shell dumpsys meminfo "$app" | grep -oE 'TOTAL PSS: +[0-9]+' | grep -oE '[0-9]+'; }
right_after="$(in_use)"
sleep 90
later="$(in_use)"
echo "Memory: $((right_after / 1024)) MB right after the search, $((later / 1024)) MB 90 s later"
[ "$later" -lt "$right_after" ] || fail "The models are still in memory."
# And they are opened again when somebody needs them.
db "UPDATE images SET finished = 0, tries = 0 WHERE id IN (SELECT id FROM images ORDER BY id LIMIT 40)"
tap
wait_for "another search to end" 300 has_said '^ended done'
same_app "after the models were given back"
left="$(db 'SELECT count(*) FROM images WHERE finished = 0')"
[ "$left" = 0 ] || fail "$left images could not be opened again."
no_crash idle
echo "Good: every hard case, and all $total images were read."
