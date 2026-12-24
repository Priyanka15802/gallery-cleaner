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
xcrun simctl install "$phone" "$app"
xcrun simctl privacy "$phone" grant photos "$id"

# run <part> <seconds>
run() {
  local log="$out/$1.txt" launch end=$((SECONDS + $2))
  echo "== $1"
  SIMCTL_CHILD_LAB_RUN="$1" SIMCTL_CHILD_LAB_LABELS="$out/labels.json" \
    xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" >"$log" 2>&1 &
  launch=$!
  until grep -q 'LAB_RUN finished' "$log"; do
    if grep -q 'LAB_RUN failed' "$log" || [ "$SECONDS" -ge "$end" ] || ! kill -0 "$launch" 2>/dev/null; then
      echo "::error::The $1 part did not finish."
      tail -60 "$log"
      xcrun simctl io "$phone" screenshot "$out/screen.png" || true
      exit 1
    fi
    sleep 2
  done
  kill "$launch" 2>/dev/null || true
  grep LAB_RUN "$log"
  cp "$(xcrun simctl get_app_container "$phone" "$id" data)/Library/Application Support/engine/"*.json* "$out/"
}

run prepare 600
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
  if [ -n "${ONLY_READ:-}" ]; then exit 0; fi
fi
run scan 1800
python3 tool/score_iphone.py "$out"

echo "== bin"
cd apps/engine_lab/ios
xcodebuild test -workspace Runner.xcworkspace -scheme RunnerUITests \
  -destination "id=$phone" -resultBundlePath "$out/bin.xcresult" >"$out/bin.txt" 2>&1 ||
  { grep -E "error:|LAB_RUN|No button|Button" "$out/bin.txt" | head -80; exit 1; }
grep -E "Test Case|TEST" "$out/bin.txt"
