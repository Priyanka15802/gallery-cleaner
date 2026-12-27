#!/usr/bin/env bash
# Walks the real app on a connected emulator, on a part of the drawn test gallery: first
# the release build until it shows the good-morning shelf, then the whole path
# in integration_test/walk_test.dart, and at last a phone without any forward.
# Presses the buttons in the phone's own questions, and takes a picture of every
# screen: in the light, in the dark, with the largest text and in every language.
# They are in out/walk. Started by hand on GitHub, it also prints them into the log.
# Deletes images, so never run it on a real phone.
# Usage: walk_on_emulator.sh
set -euo pipefail
cd "$(dirname "$0")/../../.."
# Only on this branch, to take the film. Never merged.
[ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" -ge 34 ] || exit 0
exec bash apps/app/tool/film_search_behind.sh
[ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }
app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
out="$PWD/out/walk"
mkdir -p "$out"

look() {
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || return 1
  adb shell cat /sdcard/screen.xml 2>/dev/null
}

# Presses the button that the walk asked for, if this screen is a question of the
# phone. Only one reader of the screen may run at a time.
questions=0
answer() {
  local want spot
  want="$(adb shell run-as "$app" cat code_cache/answer 2>/dev/null | grep -xE 'yes|no')" || want=yes
  spot="$(python3 tool/find_button.py "$want" <<<"$1")" || return 0
  questions=$((questions + 1))
  adb exec-out screencap -p >"$out/$2-question-$questions.png" || true
  echo "Question $questions: pressing $want at $spot"
  # shellcheck disable=SC2086
  adb shell input tap $spot
}

# What the walk asks for: "picture <name>" or "look dark".
wish() {
  local what name
  read -r what name <<<"$(adb shell run-as "$app" cat code_cache/wish 2>/dev/null | tr -d '\r')"
  case "$what $name" in
    " ") return ;;
    "picture "*) adb exec-out screencap -p >"$out/${name//[^a-z0-9-]/}.png" || true ;;
    "look dark") adb shell cmd uimode night yes >/dev/null ;;
    "look light") adb shell cmd uimode night no >/dev/null ;;
    *) echo "::warning::Nobody knows how to do \"$what $name\"." ;;
  esac
  adb shell run-as "$app" rm -f code_cache/wish
}

press_buttons() {
  local screen
  while true; do
    sleep 0.3
    wish
    # Reading the screen is hard work for the phone and would slow the scan
    # down, so only when something else than the app is in front.
    if adb shell dumpsys window | grep mCurrentFocus | grep -q "$app/"; then continue; fi
    screen="$(look)" || continue
    answer "$screen" walk
  done
}

# swipe <from> <to> <milliseconds>: along the middle, in hundredths of the height.
swipe() {
  adb shell input swipe $((wide / 2)) $((high * $1 / 100)) $((wide / 2)) $((high * $2 / 100)) "$3"
}

# wait_for <words> <seconds> [scroll]: sets spot to where they are. Ends with 1
# when they do not come. What is below the edge of the screen is not in the dump.
wait_for() {
  local end=$((SECONDS + $2)) screen= tries=0
  while [ "$SECONDS" -lt "$end" ]; do
    if screen="$(look)"; then
      if spot="$(python3 apps/app/tool/screen.py "$1" <<<"$screen")"; then return; fi
      answer "$screen" release
    fi
    tries=$((tries + 1))
    if [ "${3:-}" = scroll ] && grep -q "package=\"$app\"" <<<"$screen"; then
      # Down the list a few times, then back to its top.
      if [ $((tries % 6)) -lt 4 ]; then swipe 62 31 300
      else swipe 31 93 200; fi
    fi
    sleep 1
  done
  echo "::error::\"$1\" did not appear. The screen says:"
  python3 apps/app/tool/screen.py <<<"$screen" || echo "nothing that can be read"
  echo "The phone lists $(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true) images."
  adb exec-out screencap -p >"$out/not-found.png" || true
  return 1
}

press() {
  wait_for "$1" 60 || exit 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
}

presser=
finish() {
  local code=$?
  [ -z "$presser" ] || kill "$presser" 2>/dev/null || true
  adb logcat -d >"$out/logcat.txt" || true
  if [ "$code" -ne 0 ]; then
    grep -aE ' [EF] (AndroidRuntime|flutter|MediaProvider|PermissionActivity|DEBUG)' \
      "$out/logcat.txt" | tail -40 | cut -c1-300 || true
  fi
}
trap finish EXIT
adb logcat -G 16M
adb logcat -c

# The oldest Android keeps the emulator's own small screen, 320 by 640. The others get
# one that is common on phones in India, 360 by 800, with sharp letters.
if [ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" -gt 30 ]; then
  adb shell wm size 720x1600
  adb shell wm density 320
fi
IFS=x read -r wide high <<<"$(adb shell wm size | tr -d '\r' | tail -1 | sed 's/.*: //')"

gallery="$PWD/out/walk-gallery"
# fill_phone [forwards | photos]: puts the drawn gallery on the phone, or a part of it.
fill_phone() {
  python3 apps/app/tool/small_gallery.py testdata "$gallery" "$@"

  # Shortly after starting, the phone's storage still refuses new files.
  for try in $(seq 12); do
    adb push "$gallery/." /sdcard/ >"$out/push.txt" 2>&1 && break
    [ "$try" -lt 12 ] || { echo "::error::The images could not be copied."; exit 1; }
    sleep 5
  done
  adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
  drawn="$(find "$gallery" -type f | wc -l)"
  listed=0
  for _ in $(seq 60); do
    listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
    [ "$listed" -lt "$drawn" ] || break
    sleep 2
  done
  [ "$listed" -ge "$drawn" ] || { echo "::error::The phone lists only $listed of $drawn images."; exit 1; }
  echo "$listed images on the phone"
}

# 163 images of every kind are enough for the release build. All 826 take an emulator
# up to half an hour.
fill_phone forwards

# What people install: no --dart-define, so this also proves that a release
# build uses the real engine.
(cd apps/app && flutter build apk --release --target-platform android-x64)
adb install -r apps/app/build/app/outputs/flutter-apk/app-release.apk
adb shell am start -W -n "$app/gallery.cleaner.app.MainActivity" >/dev/null
words() { python3 -c 'import json, sys; print(json.load(open("apps/app/lib/l10n/app_en.arb"))[sys.argv[1]])' "$1"; }
press "$(words welcomeButton)"
press "$(words permissionButton)"
began=$SECONDS
failed=0
if wait_for "$(words shelfGoodMorning)" 600 scroll; then
  echo "The release build shows the good-morning shelf after $((SECONDS - began)) seconds."
else
  failed=1
fi
adb exec-out screencap -p >"$out/release.png"
adb uninstall "$app" >/dev/null

# Now with photos and screenshots too, and enough greetings for a look at the year.
fill_phone
# One forwarded video, and the same one again.
videos="/sdcard/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Video"
adb shell mkdir -p "'$videos'"
for name in VID-20260912-WA0004 VID-20261018-WA0011; do
  adb push testdata/video.mp4 "$videos/$name.mp4" >/dev/null
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null

press_buttons &
presser=$!
(cd apps/app && flutter test integration_test/walk_test.dart -d emulator-5554 --dart-define=ENGINE=real) || failed=1

# And once a phone whose owner never got a forward.
adb uninstall "$app" >/dev/null || true
adb shell rm -rf /sdcard/Android/media/com.whatsapp /sdcard/Android/media/com.whatsapp.w4b \
  /sdcard/WhatsApp /sdcard/Pictures /sdcard/Download /sdcard/DCIM || true
fill_phone photos
(cd apps/app && flutter test integration_test/walk_test.dart -d emulator-5554 \
  --dart-define=ENGINE=real --dart-define=NO_FORWARDS=true) || failed=1

# For helpers that cannot open the files of a run.
if [ "${GITHUB_WORKFLOW:-}" = walk ] && [ "${GITHUB_EVENT_NAME:-}" = workflow_dispatch ]; then
  # The workflow drew the gallery with this Python, which has Pillow.
  /tmp/pillow/bin/python apps/app/tool/pictures_to_log.py "$out"
fi
exit "$failed"
