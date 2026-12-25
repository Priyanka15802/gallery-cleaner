#!/usr/bin/env bash
# Walks the real app on a connected emulator, on the drawn test gallery: first
# the release build until it shows the good-morning shelf, then the whole path
# in integration_test/walk_test.dart. Presses the buttons in the phone's own
# questions. Deletes images, so never run it on a real phone.
# Usage: walk_on_emulator.sh
set -euo pipefail
cd "$(dirname "$0")/../../.."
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

press_buttons() {
  local screen
  while true; do
    sleep 1
    # Reading the screen is hard work for the phone and would slow the scan
    # down, so only when something else than the app is in front.
    if adb shell dumpsys window | grep mCurrentFocus | grep -q "$app/"; then continue; fi
    screen="$(look)" || continue
    answer "$screen" walk
  done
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
      if [ $((tries % 6)) -lt 4 ]; then adb shell input swipe 160 400 160 200 300
      else adb shell input swipe 160 200 160 600 200; fi
    fi
    sleep 1
  done
  echo "::error::\"$1\" did not appear. The screen says:"
  python3 apps/app/tool/screen.py <<<"$screen" || echo "nothing that can be read"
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
  [ -z "${measurer:-}" ] || kill "$measurer" || true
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

# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  adb push testdata/gallery/. /sdcard/ >"$out/push.txt" 2>&1 && break
  [ "$try" -lt 12 ] || { echo "::error::The images could not be copied."; exit 1; }
  sleep 5
done
adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
drawn="$(($(wc -l <testdata/labels.csv) - 1))"
listed=0
for _ in $(seq 60); do
  listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -lt "$drawn" ] || break
  sleep 2
done
[ "$listed" -ge "$drawn" ] || { echo "::error::The phone lists only $listed of $drawn images."; exit 1; }
echo "$listed images on the phone"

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

press_buttons &
presser=$!
# MEASURE
(while sleep 100; do echo "MEASURE $(date +%T)"; adb shell top -b -n1 -d3 -m 14 -o %CPU,CMDLINE | tail -14; adb shell "top -b -H -n1 -m 14 -p \$(pidof $app) -o %CPU,CMD" | tail -14; done) &
measurer=$!
store=real
[ "$(adb shell getprop ro.build.version.sdk | tr -d '\r')" != 30 ] || store=fake
(cd apps/app && flutter test integration_test/walk_test.dart -d emulator-5554 --dart-define=ENGINE=real --dart-define=STORE=$store) || failed=1
exit "$failed"
