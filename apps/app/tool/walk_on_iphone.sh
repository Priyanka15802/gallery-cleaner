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

xcrun simctl bootstatus "$phone" -b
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
fill_phone
gallery=

# new_phone <photos or nothing> <name of the picture>: erases it, fills it and starts the app.
new_phone() {
  kill "$log" 2>/dev/null || true
  xcrun simctl shutdown "$phone"
  xcrun simctl erase "$phone"
  xcrun simctl bootstatus "$phone" -b
  listen
  gallery="$1"
  fill_phone ${gallery:+"$gallery"}
  first_start "$2"
}

# walk <test> <language> <prefix>
walk() {
  echo "== $1 $2 $3"
  TEST_RUNNER_WALK_WORDS="$PWD/apps/app/lib/l10n/app_$2.arb" \
    TEST_RUNNER_WALK_PICTURES="$out" TEST_RUNNER_WALK_PREFIX="$3" \
    xcodebuild test-without-building "${same[@]/Runner.xcworkspace/apps/app/ios/Runner.xcworkspace}" \
    -destination "id=$phone" -parallel-testing-enabled NO -collect-test-diagnostics never \
    -only-testing:"RunnerUITests/WalkTests/$1" >"$out/$3$1.txt" 2>&1 || {
    # A slow phone that was just erased (B71). Only a new one surely forgets that it was asked.
    if grep -q "^WALK no question" "$out/$3$1.txt" && [[ "$3" != *again- ]]; then
      echo "::warning::$1: the phone did not show its question about photos. Once more."
      new_phone "$gallery" first-start-again
      walk "$1" "$2" "$3again-"
      return
    fi
    grep -E "error:|^WALK|    t =.*Tap" "$out/$3$1.txt" | cut -c1-300 | tail -40
    echo "The screen says:"
    sed -n '/ON-THE-SCREEN/,/Path to element/p' "$out/$3$1.txt" | grep label: | cut -c1-250 | head -80
    echo "::error::$1 failed. The pictures of the way there are kept with this run."
    return 1
  }
  grep -E "^WALK|^Test Case" "$out/$3$1.txt"
}

listen() {
  xcrun simctl spawn "$phone" log stream --level debug --style compact \
    --predicate 'process == "Runner" AND eventMessage CONTAINS "flutter:"' >>"$out/app.txt" 2>&1 &
  log=$!
}
listen
good=1
# The first start of an app on a new phone can take longer than the test waits.
app="$out/../walk-build/Build/Products/Debug-iphonesimulator/Runner.app"
id="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
first_start() {
  local try
  xcrun simctl install "$phone" "$app"
  for try in 1 2 3 4; do
    xcrun simctl launch "$phone" "$id" && break
    [ "$try" -lt 4 ] || { echo "::error::The app does not start."; exit 1; }
    sleep 15
  done
  sleep 15
  xcrun simctl io "$phone" screenshot "$out/$1.png" >/dev/null 2>&1 || true
  xcrun simctl terminate "$phone" "$id" || true
}
first_start first-start

# Everything after this needs what it allows and finds.
walk testMoving en moving- || exit 1
walk testTheOtherScreens en others- || good=0

xcrun simctl ui "$phone" appearance dark
walk testALook en dark- || good=0
xcrun simctl ui "$phone" appearance light
xcrun simctl ui "$phone" content_size accessibility-extra-large
walk testALook en large- || good=0
xcrun simctl ui "$phone" content_size large
# The phone's own settings, as when a person chooses Hindi for the phone.
xcrun simctl spawn "$phone" defaults write "Apple Global Domain" AppleLanguages -array hi-IN en-IN
walk testALook hi hindi- || good=0
xcrun simctl spawn "$phone" defaults write "Apple Global Domain" AppleLanguages -array mr-IN en-IN
walk testALook mr marathi- || good=0
xcrun simctl spawn "$phone" defaults delete "Apple Global Domain" AppleLanguages
walk testErasing en erasing- || good=0

# And once a phone whose owner never got a forward.
new_phone photos first-start-none
walk testNoForwards en none- || good=0

# And somebody who shares only some photos. Without the app, the phone forgets the answer.
xcrun simctl uninstall "$phone" "$id"
xcrun simctl install "$phone" "$app"
walk testSomePhotos en some- || good=0

# What does not fit, or went wrong without closing the app.
if grep -E "EXCEPTION CAUGHT|overflowed by|Unhandled Exception" "$out/app.txt"; then
  echo "::error::The app reported a mistake of its own. out/walk-iphone/app.txt says more."
  good=0
fi
[ "$good" = 1 ]
