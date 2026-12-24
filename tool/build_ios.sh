#!/usr/bin/env bash
# Builds each app that exists for the iPhone simulator, then runs the app's own
# iPhone tests there. No Apple account needed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out
for app in app engine_lab; do
  dir="apps/$app"
  if [ ! -d "$dir/ios" ]; then
    echo "Skipping $app: it has not been created yet."
    continue
  fi
  (cd "$dir" && flutter pub get && flutter build ios --simulator --debug)
  # The runner may be an Intel Mac, and the owner's Mac may not be.
  lipo "$dir/build/ios/iphonesimulator/Runner.app/Frameworks/App.framework/App" -verify_arch arm64
  ditto -c -k --keepParent "$dir/build/ios/iphonesimulator/Runner.app" "out/$app-iphone-simulator.zip"
done

# The tests in apps/app/ios/RunnerTests, such as buying Pro in Apple's local test shop.
phone="$(xcrun simctl list devices available --json | python3 -c '
import json, re, sys
phones = [([int(n) for n in re.findall(r"\d+", runtime)], phone["name"], phone["udid"])
          for runtime, found in json.load(sys.stdin)["devices"].items() if "iOS" in runtime
          for phone in found if phone["name"].startswith("iPhone")]
print(max(phones)[2] if phones else "")')"
[ -n "$phone" ] || { echo "::error::This Mac has no iPhone simulator."; exit 1; }
mkdir -p build
echo "Running the app's iPhone tests"
if ! (cd apps/app/ios && xcodebuild test -project Runner.xcodeproj -scheme Runner \
  -only-testing:RunnerTests -destination "platform=iOS Simulator,id=$phone") >build/ios_tests.txt 2>&1; then
  grep -E "error:|Test Case .*failed" build/ios_tests.txt | sort -u | head -40 || true
  tail -40 build/ios_tests.txt
  echo "::error::The app's iPhone tests failed. They belong to Track B."
  exit 1
fi
grep -E "^Test Case .*(passed|failed)|Executed [0-9]+ test" build/ios_tests.txt
