#!/usr/bin/env bash
# Films, on a connected emulator, a search that goes on behind another app: Start, another
# app, the notification with its progress, Stop, and back in the app. Google asks for such a
# film before a bundle with this may go to people. The steps are the ones in
# store/words/forms/google_play_search_behind_other_apps.md.
# It uses the drawn test gallery only, and puts the film into out/film_behind. Started by
# hand on GitHub, it also prints what the phone filmed into the log, in base64.
# Draw the gallery first: testdata/make_gallery.py. Erases the app's data on the phone.
# Usage: film_search_behind.sh
set -euo pipefail
cd "$(dirname "$0")/../../.."
[ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }
[ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" -ge 34 ] \
  || { echo "::error::Google wants to see Android 14 or later."; exit 1; }
app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
out="$PWD/out/film_behind"
rm -rf "$out"
mkdir -p "$out"
words() { python3 -c 'import json, sys; print(json.load(open("apps/app/lib/l10n/app_en.arb"))[sys.argv[1]])' "$1"; }
start="$(words welcomeButton)"
going_on="$(words scanBehind)"
stop="$(words scanStop)"
stopped="$(words scanStopped)"

picture() { adb exec-out screencap -p >"$out/$1.png" || true; }
# find_words <words>: sets spot to where they are on the screen.
find_words() {
  local screen
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || return 1
  screen="$(adb shell cat /sdcard/screen.xml)"
  spot="$(python3 apps/app/tool/screen.py "$1" <<<"$screen")"
}
# wait_for <words> <seconds>
wait_for() {
  local end=$((SECONDS + $2))
  until find_words "$1"; do
    if [ "$SECONDS" -ge "$end" ]; then
      echo "::warning::\"$1\" did not appear. The screen says:"
      adb shell cat /sdcard/screen.xml | python3 apps/app/tool/screen.py || true
      picture not-found
      return 1
    fi
    sleep 1
  done
}
# Only a touch that comes through the emulator's glass gets a dot in the film. What
# `adb shell input` does stays unseen, so it is the way out when the glass does not work.
glass=yes
# touch_glass <across> <down> <1 or 0>: the finger is there, or has left. The glass has the size
# that the emulator was made with, and the screen sits in the middle of it.
touch_glass() {
  local spots
  spots="$(python3 -c '
import sys
x, y, wide, high, glass_wide, glass_high = map(int, sys.argv[1:])
scale = min(glass_wide / wide, glass_high / high)
print(round((glass_wide - wide * scale) / 2 + x * scale), round((glass_high - high * scale) / 2 + y * scale))
' "$1" "$2" "$wide" "$high" "$glass_wide" "$glass_high")"
  # shellcheck disable=SC2086
  adb emu event mouse $spots 0 "$3" >/dev/null
}
# tap "<across> <down>"
tap() {
  local x y
  read -r x y <<<"$1"
  if [ "$glass" = yes ]; then
    touch_glass "$x" "$y" 1
    sleep 0.2
    touch_glass "$x" "$y" 0
  else
    adb shell input tap "$x" "$y"
  fi
}
home() { adb shell input keyevent KEYCODE_HOME; }
open_app() {
  adb shell am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER \
    -n "$app/gallery.cleaner.app.MainActivity" >/dev/null
}
# With a finger, from the top edge.
pull_down() {
  if [ "$glass" = yes ]; then
    for part in 0 3 7 12 18 25 33 42 51 60; do touch_glass $((wide / 2)) $((high * part / 100 + 3)) 1; done
    touch_glass $((wide / 2)) $((high * 60 / 100 + 3)) 0
  else
    adb shell input swipe $((wide / 2)) 5 $((wide / 2)) $((high * 6 / 10)) 350
  fi
}
# As if newly installed, and already allowed to see the photos and to show notifications.
prepare() {
  adb shell cmd statusbar collapse
  adb shell pm clear "$app" >/dev/null
  adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES
  adb shell pm grant "$app" android.permission.READ_MEDIA_VIDEO
  adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS
  home
  sleep 3
}

for try in $(seq 12); do
  adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1 && break
  [ "$try" -lt 12 ] || { echo "::error::The images could not be copied."; exit 1; }
  sleep 5
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
(cd apps/app && flutter build apk --release --target-platform android-x64 -P searchBehind=true)
adb install -r apps/app/build/app/outputs/flutter-apk/app-release.apk

# The phone: a common size, no messages, off the charger, and a dot where the finger is.
bash tool/adb_root.sh || true
adb shell setprop persist.adb.notify 0 || true
adb shell wm size 720x1600
adb shell wm density 320
wide=720 high=1600
IFS=x read -r glass_wide glass_high <<<"$(adb shell wm size | tr -d '\r' | sed -n 's/Physical size: //p')"
echo "The glass has $glass_wide by $glass_high points"
adb shell cmd notification set_dnd priority || true
adb shell dumpsys battery unplug
adb shell settings put system show_touches 1
adb shell settings put system screen_off_timeout 1800000

# Another app that shows nothing of anybody. Not every phone has a calculator.
other=
for name in com.google.android.calculator com.android.calculator2 \
  com.google.android.deskclock com.android.deskclock com.android.settings; do
  # The last line names what a tap on the app's icon opens.
  opens="$(adb shell cmd package resolve-activity --brief -c android.intent.category.LAUNCHER "$name" | tr -d '\r' | tail -1)"
  if [[ "$opens" == */* ]]; then other="$opens"; break; fi
done
echo "The other app is $other"
adb shell am start -n "$other" >/dev/null
sleep 8
# A tip that the clock shows until somebody taps it.
if find_words "Dismiss" || find_words "You can find the privacy policy here"; then tap "$spot"; fi
sleep 1
picture other-app

# What an emulator says about itself, such as "Serial console enabled", would only distract.
adb shell cmd notification list </dev/null | tr -d '\r' | { grep -F '|android|' || true; } | while read -r key; do
  adb shell "cmd notification snooze --for 3600000 '$key'" </dev/null || true
done

# Once without the camera. Reading the screen takes seconds, so the film uses the places
# that are found here.
prepare
open_app
wait_for "$start" 60
start_at="$spot"
tap "$start_at"
if ! wait_for "$going_on" 20; then
  glass=no
  tap "$start_at"
  wait_for "$going_on" 60
fi
echo "The finger can be seen: $glass"
picture searching
home
sleep 1
adb shell am start -n "$other" >/dev/null
sleep 8
pull_down
sleep 3
picture notification
expand_at=
if ! wait_for "$stop" 15; then
  # Android may show only the first line.
  wait_for "Expand" 15
  expand_at="$spot"
  tap "$expand_at"
  sleep 1
  wait_for "$stop" 15
  picture expanded
fi
stop_at="$spot"
tap "$stop_at"
sleep 3
picture after-stop
adb shell cmd statusbar collapse
open_app
wait_for "$stopped" 60
picture stopped
echo "Start is at $start_at, Expand at ${expand_at:-no place}, Stop at $stop_at."

# at <seconds>: waits until the film is that long.
at() { python3 -c 'import sys, time; time.sleep(max(0, float(sys.argv[1]) + float(sys.argv[2]) - time.time()))' "$began" "$1"; }
film() {
  prepare
  adb shell screenrecord --bit-rate 6000000 --time-limit 40 /sdcard/film.mp4 &
  local camera=$!
  sleep 1
  began="$(date +%s.%N)"
  open_app
  at 3.5; tap "$start_at"
  at 10; home
  at 11; adb shell am start -n "$other" >/dev/null
  at 14.5; pull_down
  if [ -n "$expand_at" ]; then at 16.5; tap "$expand_at"; fi
  at 22.5; tap "$stop_at"
  at 24.5; adb shell cmd statusbar collapse
  at 25.5; open_app
  at 31
  # So that the phone finishes the file.
  adb shell pkill -INT screenrecord || true
  wait "$camera" || true
  sleep 1
  adb pull /sdcard/film.mp4 "$out/film-$1.mp4"
  adb shell rm /sdcard/film.mp4
  wait_for "$stopped" 10
}
failed=1
for take in 1 2 3; do
  if film "$take"; then failed=0; break; fi
  echo "Take $take did not end where it should."
done

# The phone writes a picture only when something moves, and players and YouTube like an even
# pace. The last picture stays for three seconds, as it did on the phone.
if [ "$failed" = 0 ] && command -v ffmpeg >/dev/null; then
  ffmpeg -v error -y -i "$out/film-$take.mp4" -an -vf "fps=30,tpad=stop_mode=clone:stop_duration=3" \
    -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p -movflags +faststart "$out/search_behind.mp4"
fi

# For helpers that cannot open the files of a run.
if [ "${GITHUB_EVENT_NAME:-}" = workflow_dispatch ]; then
  /tmp/pillow/bin/python apps/app/tool/pictures_to_log.py "$out"
  for file in "$out"/film-*.mp4; do
    echo "FILM $(basename "$file") $(sha256sum "$file" | cut -d' ' -f1)"
    base64 -w 30000 "$file" | sed "s/^/FILMPART $(basename "$file") /"
  done
fi
exit "$failed"
