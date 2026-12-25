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
  # Google's ML Kit reports usage to Google. Apple's Vision does its work here.
  if grep -rliE 'MLKit|GoogleDataTransport' "$dir/build/ios/iphonesimulator/Runner.app"; then
    echo "::error::ML Kit is in the iPhone build of $app."
    exit 1
  fi
  ditto -c -k --keepParent "$dir/build/ios/iphonesimulator/Runner.app" "out/$app-iphone-simulator.zip"
done

# The tests in apps/app/ios/RunnerTests, such as buying Pro in Apple's local test shop.
# That shop does not open in the simulators of iOS 26.3 to 26.5 (SKInternalErrorDomain 3,
# github.com/flutter/flutter/issues/184678), so an older one goes first when there is one.
phone="$(xcrun simctl list devices available --json | python3 -c '
import json, re, sys
phones = []
for runtime, found in json.load(sys.stdin)["devices"].items():
    version = [int(n) for n in re.findall(r"\d+", runtime.split("iOS-")[-1])]
    for phone in found:
        if "iOS-" in runtime and phone["name"].startswith("iPhone"):
            broken = [26, 3] <= version[:2] <= [26, 5]
            phones.append((not broken, version, phone["name"], phone["udid"]))
if phones:
    _, version, name, udid = max(phones)
    print(name, "with iOS", ".".join(map(str, version)), file=sys.stderr)
    print(udid)')"
[ -n "$phone" ] || { echo "::error::This Mac has no iPhone simulator."; exit 1; }
mkdir -p build
log="$PWD/build/ios_tests.txt"
# within <minutes> <command>: a Mac that hangs would otherwise say nothing for an hour.
within() { perl -e 'alarm 60 * shift; exec @ARGV or die "$!\n"' "$@"; }

# try <what> <minutes> <command>: runs it in apps/app/ios, and shows its output only if it fails.
try() {
  local what="$1" code=0
  shift
  echo "$(date +%T) $what"
  (cd apps/app/ios && within "$@") >"$log" 2>&1 || code=$?
  [ "$code" -eq 0 ] && return
  grep -E "error:|Test Case .*(passed|failed)" "$log" | sort -u | head -40 || true
  tail -60 "$log" | cut -c1-400
  if [ "$code" -eq 142 ]; then echo "::error::$what: this took too long and was stopped."
  elif grep -qE "Test Case .*failed|RunnerTests.*error:" "$log"; then
    echo "::error::$what: this failed in apps/app/ios/RunnerTests, which belongs to Track B."
  else echo "::error::$what: this failed."; fi
  exit 1
}

# Built like Flutter builds the app, so that its work is used again, and before the
# simulator starts, because GitHub's Macs are too slow for both at once.
same=(-workspace Runner.xcworkspace -scheme Runner "BUILD_DIR=$PWD/apps/app/build/ios" COMPILER_INDEX_STORE_ENABLE=NO)
try "Building the app's iPhone tests" 15 xcodebuild build-for-testing -quiet "${same[@]}" \
  -configuration Debug -sdk iphonesimulator -destination "generic/platform=iOS Simulator"
try "Starting an iPhone simulator" 10 xcrun simctl bootstatus "$phone" -b
# The test shop sometimes signs its first purchase with a certificate that iOS calls
# expired, so a failed test gets two more tries, and a warning tells about it.
try "Running the app's iPhone tests" 20 xcodebuild test-without-building "${same[@]}" \
  -configuration Debug -sdk iphonesimulator -destination "platform=iOS Simulator,id=$phone" \
  -only-testing:RunnerTests -parallel-testing-enabled NO -collect-test-diagnostics never \
  -retry-tests-on-failure -test-iterations 3 -destination-timeout 300
grep -E "error:|^Test Case .*(passed|failed)" "$log" | sort -u
if grep -q "^Test Case .*failed" "$log"; then
  echo "::warning::An iPhone test of the app failed first and passed when it was tried again."
fi
echo "$(date +%T) The app's iPhone tests passed"
