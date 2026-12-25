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

adb logcat -G 16M
adb logcat -c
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
