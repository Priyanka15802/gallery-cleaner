#!/usr/bin/env bash
# Walks through the real app in an iPhone simulator, on a part of the drawn test
# gallery, from Welcome to erasing the app's data: ios/RunnerUITests/WalkTests.swift.
# On the way it looks at the first screens in the dark, with large text, in Hindi and in
# Marathi, and at last at a phone without any forward, and at one that shares only some photos.
# Pictures of every screen are in out/walk-iphone. Needs a Mac and testdata/gallery.
# Usage: walk_on_iphone.sh
set -euo pipefail
cd "$(dirname "$0")/../../.."
out="$PWD/out/walk-iphone"
rm -rf "$out"
mkdir -p "$out"

# The newest iPhone that this Mac has. Always a new one, without old photos.
read -r kind system <<<"$(xcrun simctl list -j | python3 -c '
import json, sys
found = json.load(sys.stdin)
system = max((r for r in found["runtimes"] if r["isAvailable"] and r["platform"] == "iOS"),
             key=lambda r: [int(n) for n in r["version"].split(".")])
kinds = [k["identifier"] for k in system["supportedDeviceTypes"] if k["productFamily"] == "iPhone"]
usual = [k for k in kinds if k.endswith("iPhone-17")]
print((usual or kinds)[-1], system["identifier"])')"
phone="$(xcrun simctl create walk "$kind" "$system")"
echo "$kind with $system"
log=
finish() {
  [ -z "$log" ] || kill "$log" 2>/dev/null || true
  xcrun simctl shutdown "$phone" >/dev/null 2>&1 || true
  xcrun simctl delete "$phone" >/dev/null 2>&1 || true
}
trap finish EXIT

# Flutter cannot make a release build for a simulator, so the real engine has to
# be asked for. Xcode takes the choice from the files that Flutter writes here.
(cd apps/app && flutter build ios --simulator --debug --dart-define=ENGINE=real)
cd apps/app/ios
same=(-workspace Runner.xcworkspace -scheme RunnerUITests -derivedDataPath "$out/../walk-build")
xcodebuild build-for-testing -quiet "${same[@]}" -destination "generic/platform=iOS Simulator" \
  COMPILER_INDEX_STORE_ENABLE=NO >"$out/build.txt" 2>&1 ||
  { grep "error:" "$out/build.txt"; tail -30 "$out/build.txt"; exit 1; }
cd ../../..

# fill_phone [photos]: puts the drawn gallery on the phone, or only its photos.
fill_phone() {
  local gallery="$PWD/out/walk-gallery" photos number=0 file
  python3 apps/app/tool/small_gallery.py testdata "$gallery" "$@"
  # Plain names, because an iPhone gives forwards no telling name.
  photos="$(mktemp -d)"
  while IFS= read -r file; do
    number=$((number + 1))
    cp -p "$file" "$photos/IMG_$(printf %04d "$number").${file##*.}"
  done < <(find "$gallery" -type f | sort)
  find "$photos" -type f -print0 | sort -z | xargs -0 xcrun simctl addmedia "$phone"
  echo "$number images on the phone"
}

id="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
app="$out/../walk-build/Build/Products/Debug-iphonesimulator/Runner.app"
round=0
# cold: as in the nightly run. warm: the app was started once before.
# busy: cold, while other programs take every processor.
for way in $WAYS; do
  round=$((round + 1))
  echo "== round $round $way $(date +%T)"
  xcrun simctl shutdown "$phone" 2>/dev/null || true
  xcrun simctl erase "$phone"
  xcrun simctl bootstatus "$phone" -b >/dev/null
  fill_phone photos
  xcrun simctl install "$phone" "$app"
  if [ "$way" = warm ]; then
    xcrun simctl launch "$phone" "$id"; sleep 15; xcrun simctl terminate "$phone" "$id" || true
  fi
  xcrun simctl spawn "$phone" log stream --style compact --predicate \
    '(process == "Runner" AND (eventMessage CONTAINS "flutter:" OR subsystem CONTAINS "TCC" OR subsystem CONTAINS "photos")) OR process == "tccd"' \
    >"$out/r$round.log" 2>&1 &
  log=$!
  hogs=()
  if [ "$way" = busy ]; then
    for _ in $(seq $((2 * $(sysctl -n hw.ncpu)))); do yes >/dev/null & hogs+=($!); done
  fi
  TEST_RUNNER_WALK_WORDS="$PWD/apps/app/lib/l10n/app_en.arb" TEST_RUNNER_WALK_PICTURES="$out" \
    TEST_RUNNER_WALK_PREFIX="r$round-$way-" \
    xcodebuild test-without-building "${same[@]/Runner.xcworkspace/apps/app/ios/Runner.xcworkspace}" \
    -destination "id=$phone" -parallel-testing-enabled NO -collect-test-diagnostics never \
    -only-testing:RunnerUITests/WalkTests/testNoForwards >"$out/r$round.txt" 2>&1 || echo "ROUND $round $way FAILED"
  [ ${#hogs[@]} -eq 0 ] || kill "${hogs[@]}" || true
  kill "$log" || true; log=
  grep -E "^WALK|^Test Case|error:|t = .*(Tap|Open|Launch|Wait for .*idle)" "$out/r$round.txt" | cut -c1-220
  if grep -q "^TREE" "$out/r$round.txt"; then
    sed -n '/^TREE$/,/^TREE-END/p' "$out/r$round.txt" | cut -c1-260 | head -160
    grep -iE "photo|prompt|request" "$out/r$round.log" | cut -c1-400 | tail -60
    for file in "$out"/r$round-*late*.png; do
      sips -s format jpeg -s formatOptions 50 -Z 700 "$file" --out /tmp/late.jpg >/dev/null
      echo "PICTURE $file"; base64 -b 4000 -i /tmp/late.jpg; echo "PICTURE-END"
    done
  fi
done
