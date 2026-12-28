#!/usr/bin/env bash
# Ten minutes of blind taps on the real app in an iPhone simulator, on a part of the drawn
# gallery: blind_taps.swift. Then a walk by the buttons with the same data, and a comparison of
# what the app knows with the phone's own list of photos. Needs a Mac and testdata/gallery.
# Usage: blind_taps_on_iphone.sh [start number] [seconds]
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/out/taps-iphone"
rm -rf "$out"
mkdir -p "$out"
id="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"

# The newest iPhone that this Mac has. Always a new one, without old photos.
read -r kind system <<<"$(xcrun simctl list -j | python3 -c '
import json, sys
found = json.load(sys.stdin)
system = max((r for r in found["runtimes"] if r["isAvailable"] and r["platform"] == "iOS"),
             key=lambda r: [int(n) for n in r["version"].split(".")])
kinds = [k["identifier"] for k in system["supportedDeviceTypes"] if k["productFamily"] == "iPhone"]
usual = [k for k in kinds if k.endswith("iPhone-17")]
print((usual or kinds)[-1], system["identifier"])')"
phone="$(xcrun simctl create taps "$kind" "$system")"
echo "$kind with $system"
place=apps/app/ios/RunnerUITests/WalkTests.swift
cp "$place" "$out/WalkTests.swift"
log=
finish() {
  cp "$out/WalkTests.swift" "$place"
  [ -z "$log" ] || kill "$log" 2>/dev/null || true
  xcrun simctl shutdown "$phone" >/dev/null 2>&1 || true
  xcrun simctl delete "$phone" >/dev/null 2>&1 || true
}
trap finish EXIT
cp tool/blind_taps.swift "$place"

# Flutter cannot make a release build for a simulator.
(cd apps/app && flutter build ios --simulator --debug --dart-define=ENGINE=real)
same=(-workspace apps/app/ios/Runner.xcworkspace -scheme RunnerUITests -derivedDataPath "$out/../taps-build")
xcodebuild build-for-testing -quiet "${same[@]}" -destination "generic/platform=iOS Simulator" \
  COMPILER_INDEX_STORE_ENABLE=NO >"$out/build.txt" 2>&1 ||
  { grep "error:" "$out/build.txt"; tail -30 "$out/build.txt"; exit 1; }

xcrun simctl bootstatus "$phone" -b
python3 apps/app/tool/small_gallery.py testdata "$out/gallery"
# Plain names, because an iPhone gives forwards no telling name.
mkdir "$out/photos"
number=0
while IFS= read -r file; do
  number=$((number + 1))
  name="IMG_$(printf %04d "$number").${file##*.}"
  cp -p "$file" "$out/photos/$name"
  [[ "$file" != */DCIM/Camera/* ]] || echo "$name" >>"$out/camera.txt"
done < <(find "$out/gallery" -type f | sort)
find "$out/photos" -type f -print0 | sort -z | xargs -0 xcrun simctl addmedia "$phone"
echo "$number images on the phone, $(wc -l <"$out/camera.txt") of them from the camera"
rm -r "$out/photos" "$out/gallery"

xcrun simctl spawn "$phone" log stream --level debug --style compact \
  --predicate 'process == "Runner" AND eventMessage CONTAINS "flutter:"' >>"$out/app.txt" 2>&1 &
log=$!
# The first start of an app on a new phone can take longer than the test waits.
xcrun simctl install "$phone" "$out/../taps-build/Build/Products/Debug-iphonesimulator/Runner.app"
for try in 1 2 3 4; do
  xcrun simctl launch "$phone" "$id" && break
  [ "$try" -lt 4 ] || { echo "::error::The app does not start."; exit 1; }
  sleep 15
done
sleep 15
xcrun simctl terminate "$phone" "$id" || true

# What the app is doing when nothing has been tapped for half a minute.
watch_for_a_standstill() {
  while sleep 5; do
    [ -f "$out/testTapping.txt" ] || continue
    [ $(($(date +%s) - $(stat -f %m "$out/testTapping.txt"))) -gt 30 ] || continue
    app="$(pgrep -f 'Runner.app/Runner$' | head -1)"
    {
      date
      if [ -n "$app" ]; then
        ps -o pid,stat,%cpu,etime -p "$app"
        sample "$app" 3 -mayDie 2>&1 | sed -n '/Call graph/,/Total number/p' | grep -A45 "main-thread"
      else
        echo "The app is not running."
      fi
      xcrun simctl spawn "$phone" log show --last 90s --style compact \
        --predicate 'process == "SpringBoard" AND eventMessage CONTAINS "tidymento"' | cut -c1-260 | tail -40
    } >"$out/standstill.txt" 2>&1
    return
  done
}

# run <test>
run() {
  echo "== $1"
  TEST_RUNNER_WALK_WORDS="$PWD/apps/app/lib/l10n/app_en.arb" TEST_RUNNER_WALK_PICTURES="$out" \
    TEST_RUNNER_WALK_PREFIX="$1-" TEST_RUNNER_TAPS_START="${start:-1000}" TEST_RUNNER_TAPS_SECONDS="${seconds:-600}" \
    xcodebuild test-without-building "${same[@]}" -destination "id=$phone" -parallel-testing-enabled NO \
    -collect-test-diagnostics never -only-testing:"RunnerUITests/BlindTaps/$1" >"$out/$1.txt" 2>&1 || {
    echo "::error::$1 failed, start number ${start:-1000}. The last twenty taps, in seconds, kind and place:"
    grep "^TAP" "$out/$1.txt" | tail -20 || true
    grep -E "error:|^WALK" "$out/$1.txt" | cut -c1-300 | tail -20 || true
    echo "The screen says:"
    sed -n '/ON-THE-SCREEN/,/Path to element/p' "$out/$1.txt" | grep label: | cut -c1-250 | head -60 || true
    # Small enough for this log, where it can be seen without a download.
    for picture in "$out/$1"-*-failed*; do
      sips -Z 500 -s format jpeg -s formatOptions 40 "$picture" --out "$out/small.jpg" >/dev/null 2>&1 &&
        echo "PICTURE $(base64 -i "$out/small.jpg" | tr -d '\n')"
    done
    echo "While nothing was tapped:"
    cut -c1-220 "$out/standstill.txt" 2>/dev/null | head -110 || true
    echo "Reports of a crash:"
    find ~/Library/Logs/DiagnosticReports -newer "$out/camera.txt" -name 'Runner*' -print -exec head -c 3000 {} \; || true
    return 1
  }
  grep -E "^WALK|^Test Case" "$out/$1.txt"
}
start="${1:-1000}"
seconds="${2:-600}"
good=1
watch_for_a_standstill &
watcher=$!
run testTapping || good=0
kill "$watcher" 2>/dev/null || true
run testWalkingAfterwards || good=0
xcrun simctl terminate "$phone" "$id" || true

echo "== What the app knows, and what the phone has"
data="$HOME/Library/Developer/CoreSimulator/Devices/$phone/data"
container="$(xcrun simctl get_app_container "$phone" "$id" data)"
python3 - "$data/Media/PhotoData/Photos.sqlite" "$(find "$container" -name scan.db | head -1)" \
  "$out/camera.txt" "$number" <<'PY' || good=0
import collections, pathlib, sqlite3, sys
photos, engine = (sqlite3.connect(f"file:{path}?mode=ro", uri=True) for path in sys.argv[1:3])
camera = set(pathlib.Path(sys.argv[3]).read_text().split())
rows = photos.execute("""SELECT a.ZUUID, a.ZTRASHEDSTATE, b.ZORIGINALFILENAME
    FROM ZASSET a JOIN ZADDITIONALASSETATTRIBUTES b ON b.ZASSET = a.Z_PK""").fetchall()
here = {uuid for uuid, trashed, _ in rows if not trashed}
deleted = {uuid for uuid, trashed, _ in rows if trashed}
short = lambda question: {row[0].split("/")[0] for row in engine.execute(question)}
known = short("SELECT id FROM images WHERE finished = 1 AND id NOT IN (SELECT id FROM bin WHERE moved = 1)")
bin_ = short("SELECT id FROM bin WHERE moved = 1")
print(f"{len(here)} in the gallery, {len(deleted)} in Recently Deleted. The app knows {len(known)} and {len(bin_)}.")
wrong = []
# A new simulator has six photos of its own.
if len(rows) < int(sys.argv[4]):
    wrong.append(f"Only {len(rows)} of {sys.argv[4]} images are left.")
if known != here:
    wrong.append(f"{len(here - known)} images are unknown to the app, and {len(known - here)} are not there.")
if bin_ - deleted:
    wrong.append(f"{len(bin_ - deleted)} are not in Recently Deleted, although the app says so.")
if moved := sorted(name for _, trashed, name in rows if trashed and name in camera):
    wrong.append(f"Photos from the camera were moved: {moved}")
ticked = engine.execute("""SELECT count(*) FROM images WHERE ticked = 1
    AND shelf IN ('protected', 'devotional', 'notSure')""").fetchone()[0]
if ticked:
    wrong.append(f"{ticked} images are ticked in advance that never should be.")
for line in wrong:
    print(f"::error::{line}")
sys.exit(bool(wrong))
PY

if grep -E "EXCEPTION CAUGHT|overflowed by|Unhandled Exception" "$out/app.txt"; then
  echo "::error::The app reported a mistake of its own. out/taps-iphone/app.txt says more."
  grep -A12 -E "EXCEPTION CAUGHT|Unhandled Exception" "$out/app.txt" | cut -c1-300 | head -60
  good=0
fi
[ "$good" = 1 ] && echo "Good: the app lived through it, and every image is where the app says."
