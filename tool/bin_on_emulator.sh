#!/usr/bin/env bash
# Tries the bin on a connected emulator: loads the drawn test gallery, runs the
# tests in apps/engine_lab/integration_test, and presses the buttons in the
# phone's own questions. Deletes images, so never run it on a real phone.
# Usage: bin_on_emulator.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }
out="$PWD/out/bin"
mkdir -p "$out"

# Presses the button that the test asked for whenever a question is open.
press_buttons() {
  local seen=0 screen want spot
  while true; do
    sleep 1
    [ ! -e "$out/hold" ] || continue
    # Only when something else than the app is in front. Reading the screen turns
    # Android's accessibility on, and each test waits at its end until that is over.
    if adb shell dumpsys window | grep mCurrentFocus | grep "$app/" >/dev/null; then continue; fi
    adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || continue
    screen="$(adb shell cat /sdcard/screen.xml 2>/dev/null)" || continue
    want="$(adb shell run-as app.shuddhify.engine_lab cat code_cache/answer 2>/dev/null | grep -xE 'yes|no')" || want=yes
    spot="$(python3 tool/find_button.py "$want" <<<"$screen")" || continue
    seen=$((seen + 1))
    printf '%s' "$screen" >"$out/question-$seen.xml"
    adb exec-out screencap -p >"$out/question-$seen.png" || true
    python3 -c 'import re,sys; print("  ", [t for t in re.findall(r" text=\"([^\"]+)\"", sys.stdin.read())])' <<<"$screen" || true
    echo "Question $seen: pressing $want at $spot"
    # shellcheck disable=SC2086
    adb shell input tap $spot
  done
}

# load <folder> <number expected in all> [images|video]: copies the files and lets
# the phone index them.
load() {
  local try kind="${3:-images}"
  # Shortly after starting, the phone's storage still refuses new files.
  for try in $(seq 12); do
    adb push "$1/." /sdcard/ >"$out/push.txt" 2>&1 && break
    grep error "$out/push.txt" | head -1
    [ "$try" -lt 12 ] || { echo "::error::The images could not be copied."; exit 1; }
    sleep 5
  done
  tail -1 "$out/push.txt"
  adb shell content call --uri content://media --method scan_volume --arg external_primary >/dev/null
  local n=0
  for _ in $(seq 60); do
    n="$(adb shell content query --uri "content://media/external/$kind/media" --projection _id | grep -c '^Row' || true)"
    [ "$n" -ge "$2" ] && { echo "$n $kind on the phone"; return; }
    sleep 2
  done
  echo "::error::The phone lists only $n of $2 $kind."
  exit 1
}

# Runs one test. The next one still runs if it fails.
failed=0
run_test() {
  (cd apps/engine_lab && flutter test "integration_test/$1.dart" -d emulator-5554) || failed=1
}

app=app.shuddhify.engine_lab
# How many of the images $1 (1,2,3) are in the gallery and not in the bin.
in_gallery() {
  adb shell content query --uri content://media/external/images/media --projection _id \
    | tr -d '\r' | sed 's/.*_id=//' | grep -cxE "${1//,/|}" || true
}
said() { adb logcat -d -s flutter | tr -d '\r' | sed -n 's/.*BIN_TEST //p'; }

# Asks to move the images $2, and closes the app's screen while the phone's
# question is open: with $1 = screen as "Don't keep activities" does, with
# $1 = app by ending the app. Then presses Allow and compares the phone with
# what the app knows when it is opened again.
closed_screen() {
  local how="$1" ids="$2" spot="" moved known left old=""
  echo "== The $how closes while the phone asks"
  adb shell am force-stop "$app"
  adb shell "run-as $app sh -c 'mkdir -p code_cache; echo $ids > code_cache/ids'"
  [ "$how" = app ] || adb shell settings put global always_finish_activities 1
  adb logcat -c
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  for _ in $(seq 60); do
    sleep 1
    adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || continue
    spot="$(adb shell cat /sdcard/screen.xml | python3 tool/find_button.py yes)" && break
  done
  [ -n "$spot" ] || { echo "::error::The phone did not ask."; said; return 1; }
  if [ "$how" = app ]; then
    old="$(adb shell pidof "$app" | tr -d '\r')"
    adb shell su 0 kill -9 "$old"
  fi
  sleep 5
  if [ "$how" = app ] && [ "$(adb shell pidof "$app" | tr -d '\r')" = "$old" ]; then
    echo "::error::The app is still running."
    return 1
  fi
  adb exec-out screencap -p >"$out/closed-$how.png" || true
  echo "Screens behind the question:"
  adb shell dumpsys activity activities | tr -d '\r' | grep -E 'Hist +#|state=' | head -12 || true
  echo "The app has said: $(said | tr '\n' ';')"
  # shellcheck disable=SC2086
  adb shell input tap $spot
  sleep 5
  left="$(in_gallery "$ids")"
  moved=$((5 - left))
  echo "After Allow the phone has moved $moved of 5. The app has said: $(said | tr '\n' ';')"
  adb shell settings put global always_finish_activities 0
  adb shell am force-stop "$app"
  adb logcat -c
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  for _ in $(seq 30); do
    known="$(said | sed -n 's/^opened, \([0-9]*\) in the bin$/\1/p' | tail -1)"
    [ -z "$known" ] || break
    sleep 1
  done
  before=$((before + moved))
  echo "Opened again, the app knows of ${known:-nothing} in the bin"
  [ "$known" = "$before" ] || { echo "::error::The phone has moved $before."; return 1; }
}

adb logcat -G 16M
adb logcat -c
# closed_screen presses for itself.
touch "$out/hold"
press_buttons &
presser=$!
finish() {
  local code=$?
  kill "$presser" 2>/dev/null || true
  adb logcat -d >"$out/logcat.txt" || true
  if [ "$code" -ne 0 ]; then
    grep -E ' [EF] (MediaProvider|MediaStore|PermissionActivity|AndroidRuntime|FuseDaemon|flutter|DatabaseUtils)' \
      "$out/logcat.txt" | tail -40 | cut -c1-300 || true
  fi
}
trap finish EXIT

drawn="$(($(wc -l <testdata/labels.csv) - 1))"
load testdata/gallery "$drawn"

(cd apps/engine_lab && flutter build apk --debug --target-platform android-x64 \
  -t integration_test/closed_screen.dart | tail -1)
adb install -r apps/engine_lab/build/app/outputs/flutter-apk/app-debug.apk >/dev/null
adb shell pm grant "$app" android.permission.READ_MEDIA_IMAGES 2>/dev/null \
  || adb shell pm grant "$app" android.permission.READ_EXTERNAL_STORAGE
some="$(adb shell content query --uri content://media/external/images/media --projection _id \
  | tr -d '\r' | sed -n 's/.*_id=//p' | sed -n 1,10p | paste -sd,)"
before=0
closed_screen screen "$(cut -d, -f1-5 <<<"$some")" || failed=1
closed_screen app "$(cut -d, -f6-10 <<<"$some")" || failed=1
adb uninstall "$app" >/dev/null
rm "$out/hold"

run_test bin_test

# One small video, made longer with an empty part, so that each has its own size.
python3 - <<'PY'
import pathlib, struct
video = pathlib.Path("testdata/video.mp4").read_bytes()
def write(path, extra, filler):
    file = pathlib.Path("out/videos") / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(video + struct.pack(">I", 8 + extra) + b"free" + filler * extra)
chat = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Video/VID-20261224-WA000"
write(chat + "1.mp4", 300_000, b"a")
write("Download/again.mp4", 300_000, b"a")
write(chat + "2.mp4", 300_000, b"b")  # The same size, another file.
write(chat + "3.mp4", 900_000, b"c")
write("DCIM/Camera/VID_20261224_101500.mp4", 200_000, b"d")
write("DCIM/Camera/VID_20261224_101500(1).mp4", 200_000, b"d")
PY
load out/videos 6 video
run_test video_test

python3 - <<'PY'
import pathlib, struct, zlib
def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))
folder = pathlib.Path("out/many/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images")
folder.mkdir(parents=True, exist_ok=True)
for i in range(2100):
    # One pixel each, no two alike.
    pixel = zlib.compress(bytes([0, i >> 8, i & 255, 90]))
    (folder / f"IMG-20261201-WA{i:04}.png").write_bytes(
        b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 1, 1, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", pixel) + chunk(b"IEND", b""))
PY
load out/many 2100
run_test bin_many_test
exit "$failed"
