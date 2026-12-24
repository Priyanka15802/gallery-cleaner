#!/usr/bin/env bash
# Runs the engine_lab checklist in an iPhone simulator with the test gallery.
# Needs a Mac, a simulator build of engine_lab, and testdata/gallery.
# Usage: iphone_on_simulator.sh <Runner.app>
set -euo pipefail
app="$(cd "$(dirname "${1:?app missing}")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.."
id="$(/usr/libexec/PlistBuddy -c 'Print CFBundleIdentifier' "$app/Info.plist")"
mkdir -p out/iphone
log=out/iphone/log.txt
: >"$log"

phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for runtime, devices in sorted(json.load(sys.stdin)["devices"].items())
         if "iOS" in runtime for d in devices if d["name"].startswith("iPhone")]
print(found[-1])')"
xcrun simctl bootstatus "$phone" -b
xcrun simctl list devices booted

# Plain names, because an iPhone gives forwards no telling name.
photos="$(mktemp -d)"
python3 - "$photos" <<'PY'
import pathlib, shutil, sys
found = sorted(p for p in pathlib.Path("testdata/gallery").rglob("*") if p.is_file())
for i, path in enumerate(found):
    shutil.copy2(path, pathlib.Path(sys.argv[1]) / f"IMG_{i:04}{path.suffix}")
PY
find "$photos" -type f -print0 | sort -z | xargs -0 -n 100 xcrun simctl addmedia "$phone"

xcrun simctl install "$phone" "$app"
xcrun simctl privacy "$phone" grant photos "$id"
SIMCTL_CHILD_LAB_RUN=1 xcrun simctl launch --console-pty "$phone" "$id" >"$log" 2>&1 &
launch=$!
trap 'kill $launch 2>/dev/null || true' EXIT

end=$((SECONDS + 1500))
until grep -q 'LAB_RUN finished' "$log"; do
  if grep -q 'LAB_RUN failed' "$log" || [ "$SECONDS" -ge "$end" ] || ! kill -0 "$launch" 2>/dev/null; then
    echo "::error::The run did not finish."
    tail -60 "$log"
    xcrun simctl io "$phone" screenshot out/iphone/screen.png || true
    exit 1
  fi
  sleep 3
done
data="$(xcrun simctl get_app_container "$phone" "$id" data)"
cp -R "$data/Library/Application Support/engine/." out/iphone/
grep LAB_RUN "$log"
