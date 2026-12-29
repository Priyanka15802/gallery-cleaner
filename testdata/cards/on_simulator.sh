#!/usr/bin/env bash
# Reads the drawn cards of C37 with the iPhone's real readers (Apple's Vision and
# our own Hindi reader), in a simulator build of engine_lab. Uses its parts
# "prepare" and "read", as tool/iphone_on_simulator.sh does.
# Usage: on_simulator.sh <Runner.app> <folder from phone_files.py>
# LAB_SIDE, if set, is the longer side the images are read at (C43).
set -euo pipefail
app="$(cd "$(dirname "${1:?app missing}")" && pwd)/$(basename "$1")"
files="$(cd "${2:?folder missing}" && pwd)"
cd "$(dirname "$0")/../.."
id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
out="$PWD/out/cards/iphone"
mkdir -p "$out"
cp "$files/iphone/labels.json" "$out/labels.json"

phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for runtime, devices in sorted(json.load(sys.stdin)["devices"].items())
         if "iOS" in runtime for d in devices if d["name"].startswith("iPhone")]
print(found[-1])')"
xcrun simctl bootstatus "$phone" -b
find "$files/photos" -type f -print0 | sort -z | xargs -0 -n 100 xcrun simctl addmedia "$phone"

xcodebuild build-for-testing -workspace apps/engine_lab/ios/Runner.xcworkspace \
  -scheme RunnerUITests -destination "id=$phone" -derivedDataPath "$out/../ui" >"$out/ui-build.txt" 2>&1 ||
  { grep "error:" "$out/ui-build.txt"; tail -30 "$out/ui-build.txt"; exit 1; }
# The phone's own question about photos needs a button pressed, which an app cannot do.
xcodebuild test-without-building -workspace apps/engine_lab/ios/Runner.xcworkspace \
  -scheme RunnerUITests -destination "id=$phone" -derivedDataPath "$out/../ui" \
  -only-testing:"RunnerUITests/LabTests/testAllowingAllPhotos" >"$out/allow.txt" 2>&1 ||
  { tail -30 "$out/allow.txt"; exit 1; }

# run <part> <seconds>: the app writes what it says and finds into $out.
run() {
  local said="$out/$1.txt" launch start=$SECONDS
  echo "== $1"
  : >"$said"
  SIMCTL_CHILD_LAB_RUN="$1" SIMCTL_CHILD_LAB_OUT="$out" SIMCTL_CHILD_LAB_SIDE="${LAB_SIDE:-1600}" \
    xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" >"$out/$1.console.txt" 2>&1 &
  launch=$!
  until grep -q '^finished' "$said"; do
    if grep -q '^failed' "$said" || [ $((SECONDS - start)) -ge "$2" ] ||
      { [ ! -s "$said" ] && [ $((SECONDS - start)) -ge 180 ]; } || ! kill -0 "$launch" 2>/dev/null; then
      echo "::error::The $1 part did not finish."
      cat "$said"
      tail -40 "$out/$1.console.txt"
      kill "$launch" 2>/dev/null || true
      return 1
    fi
    sleep 5
  done
  kill "$launch" 2>/dev/null || true
  tail -5 "$said"
}
run prepare 900
run read "${READ_SECONDS:-6000}"
# The small copies are not needed for the words, and they are large.
python3 - "$out/readings.jsonl" <<'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
rows = [json.loads(line) for line in path.read_text().splitlines() if line.strip()]
for row in rows:
    row.pop("rgba", None)
path.write_text("\n".join(json.dumps(row, ensure_ascii=False) for row in rows) + "\n")
print(f"{len(rows)} images read on the iPhone")
PY
