#!/usr/bin/env bash
# Takes the owner's own exam (B66) on a connected emulator, tap by tap, on the drawn test
# gallery: apps/engine_lab/integration_test/own_exam_test.dart. A part of the gallery comes
# a second time under yesterday's date, so that the last seven days hold enough images.
# PYTHON has to be one with Pillow. Prints a few pictures of the screen into the log, as lines
# "PICTURE <name> <base64 jpeg>", because a cloud thread cannot download a run's files.
# Usage: exam_on_emulator.sh
set -euo pipefail
cd "$(dirname "$0")/.."
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }
app=app.shuddhify.engine_lab
out="$PWD/out/exam"
python="${PYTHON:-python3}"
# shellcheck source=tool/press.sh
source tool/press.sh
rm -rf "$out"
mkdir -p "$out/gallery"

cp -R testdata/gallery/. "$out/gallery/"
# The phone's own `date` does not know the word yesterday.
now="$(adb shell date +%s | tr -d '\r')"
day="$(date -u -d "@$((now - 86400))" +%Y%m%d)"
"$python" - "$out" "$day" <<'PY'
import csv, json, pathlib, sys
out, day = pathlib.Path(sys.argv[1]), sys.argv[2]
chats = ("whatsapp", "whatsappBusiness", "telegram")
rows = [r for r in csv.DictReader(open("testdata/labels.csv")) if r["source"] in chats]
own = [r["path"] for r in rows if r["shelf"] in ("protected", "notSure")]
folder = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
for number, row in enumerate(rows[::4]):
    source = pathlib.Path("testdata/gallery") / row["path"]
    path = f"{folder}/IMG-{day}-WA{5000 + number}{source.suffix}"
    # A few bytes more, so that it is a file of its own.
    (out / "gallery" / path).write_bytes(source.read_bytes() + b"\0" * 7)
    if row["path"] in own:
        own.append(path)
(out / "own.json").write_text(json.dumps({"OWN": "|".join(own)}))
PY
expected="$(find "$out/gallery" -type f | wc -l)"

# Shortly after starting, the phone's storage still refuses new files.
for try in $(seq 12); do
  adb push "$out/gallery/." /sdcard/ >"$out/push.txt" 2>&1 && break
  [ "$try" -lt 12 ] || { echo "::error::The images could not be copied."; exit 1; }
  sleep 5
done
list_images || { echo "::error::The phone does not list its images."; exit 1; }
listed=0
for _ in $(seq 60); do
  listed="$(adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true)"
  [ "$listed" -ge "$expected" ] && break
  sleep 2
done
[ "$listed" -ge "$expected" ] || { echo "::error::The phone lists only $listed of $expected images."; exit 1; }

# Says yes to the question about photos, and takes a picture every few seconds.
watch_screen() {
  local spot number=100
  while true; do
    sleep 3
    if adb shell dumpsys window | grep mCurrentFocus | grep "$app/" >/dev/null; then
      number=$((number + 1))
      adb exec-out screencap -p >"$out/screen-$number.png" || true
      continue
    fi
    adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || continue
    spot="$(adb shell cat /sdcard/screen.xml | python3 tool/find_button.py yes)" || continue
    # shellcheck disable=SC2086
    adb shell input tap $spot
  done
}
adb logcat -G 16M
watch_screen &
watcher=$!
finish() {
  kill "$watcher" 2>/dev/null || true
  adb logcat -d >"$out/logcat.txt" || true
  rm -rf "$out/gallery"
  "$python" - "$out" <<'PY' || true
import base64, io, pathlib, sys
from PIL import Image
shots = sorted(pathlib.Path(sys.argv[1]).glob("screen-*.png"))
for shot in shots[:: max(1, -(-len(shots) // 14))] + shots[-1:]:
    try:
        image = Image.open(shot).convert("RGB")
    except OSError:
        continue
    image.thumbnail((360, 800))
    data = io.BytesIO()
    image.save(data, "JPEG", quality=60)
    print("PICTURE", shot.stem, base64.b64encode(data.getvalue()).decode())
PY
}
trap finish EXIT

cd apps/engine_lab
flutter test integration_test/own_exam_test.dart -d emulator-5554 --dart-define-from-file="$out/own.json"
