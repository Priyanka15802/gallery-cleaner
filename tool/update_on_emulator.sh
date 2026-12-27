#!/usr/bin/env bash
# Installs today's app over an old one on a connected emulator, and makes sure that the
# person finds everything as it was. Uses the old app by its buttons: a search of the drawn
# test gallery, one image kept, ten moved to the bin, one of them brought back, reminders on,
# Hindi chosen. Then the same update in the middle of a search. Deletes the app's data and
# moves images, so it refuses to run on a real phone. Needs an emulator image that allows
# root. The builds are from build_for_update.sh.
# Usage: update_on_emulator.sh <folder of the old build> <folder of today's build>
set -euo pipefail
cd "$(dirname "$0")/.."
old="${1:?the old build is missing}"
new="${2:?the new build is missing}"
app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
data="/data/user/0/$app"
out="out/update"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  exec >&2 # Also when somebody waits for an answer.
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  adb exec-out screencap -p >"$out/failed.png" || true
  adb shell dumpsys jobscheduler "$app" >"$out/jobs.txt" || true
  echo "The screen says:"
  if look; then on_screen all || true; fi
  grep -aE "FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter|Killing.*$app|Start proc.*$app" "$out/logcat.txt" | tail -40 | cut -c1-300 || true
  exit 1
}
# wait_for <what> <seconds> <command...>
wait_for() {
  local what="$1" end=$((SECONDS + $2))
  shift 2
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || fail "Waited in vain: $what."
    sleep 1
  done
}
# shellcheck source=tool/press.sh
source tool/press.sh

# The app's screen.
look() {
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 \
    && adb shell cat /sdcard/screen.xml >"$out/screen.xml" 2>/dev/null
}
on_screen() { python3 tool/app_screen.py "$@" <"$out/screen.xml"; }
shows() { look && on_screen find "$1" >/dev/null; }
is_on() { look && on_screen is_on "$1"; }
# words <old|new> <en|hi> <name> [number]: how that build says it.
words() {
  local build="$1" language="$2"
  shift 2
  python3 tool/app_screen.py say "${!build}/app_$language.arb" "$@"
}
picture() { adb exec-out screencap -p >"$out/$1.png" || true; }
tap_it() {
  local spot
  look && spot="$(on_screen "$1" "$2")" || return 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
  sleep 1
}
tap() { wait_for "\"$1\" on the screen" 60 tap_it find "$1"; }
back() { adb shell input keyevent KEYCODE_BACK; sleep 1; }
app_is_in_front() { adb shell dumpsys window | grep mCurrentFocus | grep "$app/" >/dev/null; }
# Presses yes if the phone itself asks something. The app must have asked for it.
say_yes() {
  local spot
  app_is_in_front && return 0
  look && spot="$(python3 tool/find_button.py yes <"$out/screen.xml")" || return 0
  # shellcheck disable=SC2086
  adb shell input tap $spot
}
# after_yes <command...>: true once the command is, and answers the phone until then.
after_yes() { "$@" && return 0; say_yes; return 1; }

# What the engine has written down. Empty while the app is just writing. Read only, because
# a file made by root would lock the app out.
db() { adb shell "[ ! -s $data/no_backup/scan.db ] || sqlite3 -readonly $data/no_backup/scan.db" <<<"$1" 2>/dev/null | tr -d '\r' || true; }
ask() {
  local answer="" end=$((SECONDS + 60))
  until [ -n "$answer" ]; do
    [ "$SECONDS" -lt "$end" ] || fail "The database does not answer: $1"
    answer="$(db "$1")"
  done
  echo "$answer"
}
count() { ask "SELECT count(*) FROM images WHERE $1;"; }
says() { [ "$(db "$1")" = "$2" ]; }
list() { db "SELECT group_concat(id) FROM (SELECT id FROM $1 ORDER BY id);"; }
in_bin="bin WHERE moved = 1"
is_reminding() { adb shell dumpsys jobscheduler "$app" | grep FestivalCheckService >/dev/null; }

# How many images the phone itself has in its bin. It gives them such a name.
in_phones_bin() { adb shell "find /data/media/0/ -name '.trashed-*' | wc -l" | tr -d '\r '; }

start_app() { adb shell am start -W -n "$app/gallery.cleaner.app.MainActivity" >/dev/null; }
# As a new person does. The search begins at the end of it.
first_start() {
  start_app
  tap "$(words old en welcomeButton)"
  tap "$(words old en permissionButton)"
  wait_for "the search to begin" 90 after_yes has_read 1
}
has_read() { [ "$(db 'SELECT count(*) FROM images WHERE finished = 1;')" -ge "$1" ] 2>/dev/null; }
all_read() {
  says "SELECT count(*) FROM images WHERE finished = 0 AND id NOT IN (SELECT id FROM $in_bin);" 0
}
# search_ends <old|new> <language>
search_ends() {
  local now="" last="" moved=$SECONDS start=$SECONDS seen="finished = 1"
  # Images that were read before may need the second, careful look first. Version 4 has none.
  [ "$1" = old ] || seen="finished = 1 AND second_look <> 1"
  until all_read; do
    now="$(db "SELECT count(*) FROM images WHERE $seen;")"
    if [ -n "$now" ] && [ "$now" != "$last" ]; then last="$now" moved=$SECONDS; fi
    [ $((SECONDS - moved)) -lt 240 ] || fail "The search stands still: $last of $total are done."
    sleep 5
  done
  wait_for "the end of the search" 1200 shows "$(words "$1" "$2" scanNothingMoves)"
  says 'SELECT count(*) FROM images;' "$total" || fail "It knows $(db 'SELECT count(*) FROM images;') images and not $total."
  echo "The search has ended after $((SECONDS - start)) s, $(count "ticked = 1 AND id NOT IN (SELECT id FROM $in_bin)") are ticked"
}
no_crash() {
  adb logcat -d >"$out/logcat-$1.txt"
  if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat-$1.txt" | grep -aq "$app"; then
    fail "The app crashed: $1."
  fi
  if grep -aqE "while scanning the gallery|while finishing a search|while noting that" "$out/logcat-$1.txt"; then
    fail "The engine threw an error: $1."
  fi
}
# opens_as_before <language>: today's app shows its shelves at once and asks nothing.
opens_as_before() {
  local start shelf good
  start_app
  tap "$(words new "$1" welcomeButton)"
  start=$SECONDS
  shelf="$(words new "$1" shelfGoodMorning)"
  until good="$(look && on_screen find "$shelf")" && [ -n "$good" ]; do
    app_is_in_front || fail "The phone asks something after the update."
    if on_screen find "$(words new "$1" permissionButton)" >/dev/null; then fail "The app asks for the photos again."; fi
    [ $((SECONDS - start)) -lt 30 ] || fail "The shelves are not there after 30 s."
  done
  echo "The shelves are there $((SECONDS - start)) s after the first tap, with $(count 'shelf IS NOT NULL') images"
  picture "shelves-$1"
}
# What was read stays read. Only screenshots are opened again, since version 11.
nothing_again() {
  local again
  again="$(ask "SELECT count(*) FROM images WHERE finished = 0 AND source <> 'screenshot' AND id NOT IN (SELECT id FROM $in_bin);")"
  [ "$again" -le "$1" ] || fail "The search opens $again images again, or for the first time. It should be $1 at most."
}

echo "The old app: $(cat "$old/about.txt")"
echo "Today's app: $(cat "$new/about.txt")"
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
adb shell svc power stayon true
adb shell settings put system screen_off_timeout 2147483647
# As tall as the emulator allows, so that nothing has to be scrolled into sight.
adb shell wm size 480x1280
adb shell wm density 120
total="$(($(wc -l <testdata/labels.csv) - 1))"
copy() { adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1; }
listed() { [ "$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)" -ge "$total" ]; }
wait_for "copying the images" 120 copy
list_images
wait_for "the phone to list them" 180 listed

echo "== The old app searches"
adb install -r "$old/app.apk" >/dev/null
first_start
search_ends old en
picture old-shelves

echo "== One image is kept"
tap "$(words old en shelfNotSure)"
tap "$(words old en swipeStart)"
tap "$(words old en swipeKeep)"
back
wait_for "the image to be kept" 30 says 'SELECT count(*) FROM kept;' 1
kept="$(list kept)"
back

echo "== Ten go to the bin"
tap "$(words old en shelfGoodMorning)"
tap "$(words old en reviewUntickAll)"
wait_for "the images" 30 shows "$(words old en imageFrom)"
on_screen tiles "$(words old en imageFrom)" >"$out/tiles.txt"
[ "$(wc -l <"$out/tiles.txt")" -ge 10 ] || fail "Fewer than ten images are on the screen."
while read -r spot <&3; do
  # shellcheck disable=SC2086
  adb shell input tap $spot
  sleep 0.5
done 3< <(head -10 "$out/tiles.txt")
wait_for "ten ticks" 20 shows "$(words old en reviewPicked 10)"
tap "$(words old en reviewMove)"
wait_for "the app's own question" 20 shows "$(words old en cancel)"
sleep 1
tap "$(words old en reviewMove)"
wait_for "ten in the bin" 90 after_yes says "SELECT count(*) FROM $in_bin;" 10
moved="$(list "$in_bin")"
wait_for "the app to come back" 30 app_is_in_front
picture old-done
back

echo "== One comes back"
tap "$(words old en binTitle)"
image="$(words old en binImage)"
wait_for "the images in the bin" 30 shows "$image"
wait_for "a tap on one" 30 tap_it tile "$image"
tap "$(words old en binRestoreSome 1)"
wait_for "nine in the bin" 90 after_yes says "SELECT count(*) FROM $in_bin;" 9
nine="$(list "$in_bin")"
one="$(tr , '\n' <<<"$moved" | grep -vxF -f <(tr , '\n' <<<"$nine"))"
wait_for "the app to come back" 30 app_is_in_front
back

echo "== Reminders, and Hindi"
bin="$(words old en binTitle)"
wait_for "the settings" 60 tap_it beside "$bin"
tap "$(words old en proTitle)"
tap "$(words old en proBuy)"
wait_for "Pro" 30 shows "$(words old en proOwned)"
back
reminders="$(words old en remindersTitle)"
tap "$reminders"
wait_for "the daily check" 60 after_yes is_reminding
wait_for "the app to come back" 30 app_is_in_front
wait_for "the switch to be on" 30 is_on "$reminders"
tap "हिन्दी"
wait_for "Hindi" 30 shows "$(words old hi settingsTitle)"
sleep 3
picture old-settings
back
search_ends old hi
shelved="$(count 'shelf IS NOT NULL')"
tables="$(ask 'PRAGMA user_version;')"
no_crash old

# as_it_was: true for the kept image, the bin and the one that came back.
as_it_was() {
  [ "$(list kept)" = "$kept" ] || fail "The kept image is forgotten."
  # "Kept safe" is where kept images are. No shelf offers it.
  [ "$(count "id = '$kept' AND ticked = 0 AND coalesce(shelf, 'protected') = 'protected'")" = 1 ] \
    || fail "The kept image is offered again: $(db "SELECT shelf, ticked FROM images WHERE id = '$kept';")"
  [ "$(count "id = '$one' AND ticked = 0")" = 1 ] || fail "The image that came back is ticked or lost."
  [ "$(list "$in_bin")" = "$nine" ] || fail "The app has forgotten what is in the bin."
}

echo "== The update"
echo "Before it $shelved images are on shelves, and the database has version $tables"
adb shell input keyevent KEYCODE_HOME
adb install -r "$new/app.apk" >/dev/null
opens_as_before hi
nothing_again 0
echo "The database has version $(ask 'PRAGMA user_version;') now. $(count 'finished = 0') screenshots are opened again, and $(count 'second_look = 1') images get the careful look"
[ "$(count 'shelf IS NOT NULL')" -ge $((shelved / 2)) ] || fail "Most of the shelves are empty."
as_it_was
search_ends new hi
nothing_again 0
as_it_was
# What the screen ticks, and not only what the database says.
tap "$(words new hi shelfGoodMorning)"
picks="$(count "ticked = 1 AND shelf = 'goodMorning' AND id NOT IN (SELECT id FROM $in_bin)")"
[ "$picks" -gt 1 ] || fail "Nothing is ticked on the first shelf any more."
wait_for "$picks ticks on the shelf" 30 shows "$(words new hi reviewPicked "$picks")"
back

echo "== The settings after the update"
wait_for "the settings" 60 tap_it beside "$(words new hi binTitle)"
wait_for "Hindi to be chosen" 30 is_on "हिन्दी"
wait_for "the reminders to be on" 30 is_on "$(words new hi remindersTitle)"
is_reminding || fail "The daily check for reminders is gone."
picture new-settings
back

echo "== The nine come back"
[ "$(in_phones_bin)" = 9 ] || fail "The phone has $(in_phones_bin) images in its bin and not nine."
tap "$(words new hi binTitle)"
wait_for "the nine on the screen" 30 shows "$(words new hi binImage)"
picture new-bin
tap "$(words new hi binRestoreAll)"
wait_for "an empty bin" 90 after_yes says "SELECT count(*) FROM $in_bin;" 0
wait_for "the app to come back" 30 app_is_in_front
[ "$(in_phones_bin)" = 0 ] || fail "The phone still has images in its bin."
back
search_ends new hi
ten="'$(sed "s/,/','/g" <<<"$moved")'"
[ "$(count "ticked = 1 AND id IN ($ten)")" = 0 ] || fail "An image that came back is ticked."
no_crash update

echo "== The update comes in the middle of a search"
adb uninstall "$app" >/dev/null
adb install "$old/app.apk" >/dev/null
first_start
wait_for "the first images" 600 has_read $((total / 4))
# A screenshot may be opened again, so it does not count here.
left="finished = 0 AND source <> 'screenshot'"
before="$(count "$left")"
adb install -r "$new/app.apk" >/dev/null
echo "It comes when $before images are left, and screenshots"
[ "$before" -gt 100 ] || fail "Too little is left to try it."
opens_as_before en
nothing_again "$before"
search_ends new en
[ "$(count 'finished = 0')" = 0 ] || fail "Not every image was read."
no_crash middle
echo "Good: nothing is asked again, and everything is as it was."
