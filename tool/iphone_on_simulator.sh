#!/usr/bin/env bash
# Works through the engine_lab checklist in an iPhone simulator, on the test
# gallery. Needs a Mac, a simulator build of engine_lab, and testdata/gallery.
# Usage: iphone_on_simulator.sh <Runner.app>
set -euo pipefail
app="$(cd "$(dirname "${1:?app missing}")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.."
id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
out="$PWD/out/iphone"
mkdir -p "$out"

phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for runtime, devices in sorted(json.load(sys.stdin)["devices"].items())
         if "iOS" in runtime for d in devices if d["name"].startswith("iPhone")]
print(found[-1])')"
xcrun simctl bootstatus "$phone" -b
xcrun simctl list devices booted

if [ "${ONLY_PEOPLE:-}" != 1 ] && [ "${ONLY_POSTERS:-}" != 1 ] && [ "${ONLY_NEWS:-}" != 1 ] && [ "${ONLY_MANY:-}" != 1 ] && [ "${ONLY_GREETINGS:-}" != 1 ]; then
# Plain names, because an iPhone gives forwards no telling name.
photos="$(mktemp -d)"
python3 - "$photos" "$out/labels.json" <<'PY'
import csv, json, pathlib, shutil, sys
with open("testdata/labels.csv", encoding="utf-8", newline="") as file:
    labels = list(csv.DictReader(file))
pathlib.Path(sys.argv[2]).write_text(json.dumps(labels))
for i, label in enumerate(labels):
    path = pathlib.Path("testdata/gallery", label["path"])
    shutil.copy2(path, pathlib.Path(sys.argv[1], f"IMG_{i:04}{path.suffix}"))
PY
find "$photos" -type f -print0 | sort -z | xargs -0 -n 100 xcrun simctl addmedia "$phone"

# One small video, made longer with an empty part, so that each has its own size.
videos="$(mktemp -d)"
python3 - "$videos" <<'PY'
import pathlib, struct, sys
video = pathlib.Path("testdata/video.mp4").read_bytes()
for name, extra, filler in [("a.mp4", 300_000, b"a"), ("a_again.mp4", 300_000, b"a"),
                            ("b.mp4", 300_000, b"b"), ("c.mp4", 900_000, b"c"),
                            ("IMG_9001.MOV", 200_000, b"d")]:
    pathlib.Path(sys.argv[1], name).write_bytes(
        video + struct.pack(">I", 8 + extra) + b"free" + filler * extra)
PY
xcrun simctl addmedia "$phone" "$videos"/*
fi

# ui <test>: presses the buttons in the phone's own questions, which an app
# cannot do. Also installs the app. "simctl privacy" does not grant photos.
ui() {
  echo "== $1"
  xcodebuild test-without-building -workspace apps/engine_lab/ios/Runner.xcworkspace \
    -scheme RunnerUITests -destination "id=$phone" -derivedDataPath "$out/../ui" \
    -only-testing:"RunnerUITests/LabTests/$1" >"$out/$1.txt" 2>&1 || {
    echo "::error::$1 failed."
    # Not each of the test's own looks at the screen.
    grep -vE '^ *t = ' "$out/$1.txt" | grep -E "error:|Button|StaticText" | cut -c1-400 | head -80
    tail -20 "$out/$1.txt"
    return 1
  }
  grep "Test Case" "$out/$1.txt"
}
xcodebuild build-for-testing -workspace apps/engine_lab/ios/Runner.xcworkspace \
  -scheme RunnerUITests -destination "id=$phone" -derivedDataPath "$out/../ui" >"$out/ui-build.txt" 2>&1 ||
  { grep "error:" "$out/ui-build.txt"; tail -30 "$out/ui-build.txt"; exit 1; }

# run <part> <seconds>: the app writes what it says and finds into $out, because
# the simulator sees the computer's own files and prints reach no console.
run() {
  local said="$out/$1.txt" launch start=$SECONDS
  echo "== $1"
  : >"$said"
  SIMCTL_CHILD_LAB_RUN="$1" SIMCTL_CHILD_LAB_OUT="$out" \
    xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" >"$out/$1.console.txt" 2>&1 &
  launch=$!
  until grep -q '^finished' "$said"; do
    if grep -q '^failed' "$said" || [ $((SECONDS - start)) -ge "$2" ] ||
      { [ ! -s "$said" ] && [ $((SECONDS - start)) -ge 180 ]; } || ! kill -0 "$launch" 2>/dev/null; then
      echo "::error::The $1 part did not finish."
      cat "$said"
      tail -40 "$out/$1.console.txt"
      xcrun simctl io "$phone" screenshot "$out/screen.png" >/dev/null 2>&1 || true
      sips -s format jpeg -Z 500 "$out/screen.png" --out "$out/screen.jpg" >/dev/null 2>&1 || true
      echo "The screen, as base64:"
      base64 -i "$out/screen.jpg" || true
      kill "$launch" 2>/dev/null || true
      return 1
    fi
    sleep 2
  done
  kill "$launch" 2>/dev/null || true
  cat "$said"
}

good=1
ui testAllowingAllPhotos
if [ "${ONLY_PEOPLE:-}" = 1 ]; then
  find out/people -name '*.jpg' -print0 | sort -z | xargs -0 xcrun simctl addmedia "$phone"
  run people 5400
  python3 tool/people_photos.py score out/people "$out/people.txt"
  exit
fi
if [ "${ONLY_POSTERS:-}" = 1 ]; then
  find out/posters -name '*.jpg' -print0 | sort -z | xargs -0 xcrun simctl addmedia "$phone"
  run posters 5400
  python3 tool/posters.py score out/posters "$out/posters.txt"
  exit
fi
if [ "${ONLY_NEWS:-}" = 1 ]; then
  find out/news -name '*.jpg' -print0 | sort -z | xargs -0 xcrun simctl addmedia "$phone"
  run news 5400
  python3 tool/news.py score out/news "$out/news.txt"
  exit
fi
if [ "${ONLY_GREETINGS:-}" = 1 ]; then
  find out/greetings -name '*.mp4' -print0 | sort -z | xargs -0 -n 20 xcrun simctl addmedia "$phone"
  run greetings 4800
  python3 tool/video_greetings.py score out/greetings "$out/greetings.txt"
  exit
fi
# shellcheck source=tool/iphone_hard_cases.sh
source tool/iphone_hard_cases.sh
if [ "${ONLY_MANY:-}" = 1 ]; then
  many_images
  exit
fi
run prepare 600
if [ "${ONLY_HARD:-}" = 1 ]; then
  hard_cases
  exit
fi
# The next part moves one of the videos.
run videos 300 && ui testSayingNoAndThenYes || good=0
ui testLeavingAndBeingTold || good=0
if [ "${QUICK:-}" = 1 ]; then
  echo "Without the scan of all images, as asked."
  [ "$good" = 1 ]
  exit
fi
run scan 2700 && python3 tool/score_iphone.py "$out" || good=0
if [ "${READINGS:-}" = 1 ]; then
  run read 2400
  echo "READINGS-BEGIN"
  python3 - "$out" <<'PY'
import base64, json, lzma, pathlib, sys
folder = pathlib.Path(sys.argv[1])
paths = json.loads((folder / "paths.json").read_text())
rows = [json.loads(line) for line in (folder / "readings.jsonl").read_text().splitlines()]
for row in rows:
    row.pop("rgba")
    row["path"] = paths.get(row.pop("id"))
packed = base64.b64encode(lzma.compress(json.dumps(rows).encode())).decode()
for at in range(0, len(packed), 4000):
    print(packed[at:at + 4000])
PY
  echo "READINGS-END"
fi
# In a shell of its own, because it ends at the first problem. Not with "||",
# which would let it go on after one.
set +e
(hard_cases)
[ $? = 0 ] || good=0
set -e
[ "$good" = 1 ]
