#!/usr/bin/env bash
# Buys Pro in the app in an iPhone simulator, in Apple's local test shop:
# ios/RunnerUITests/ProTests.swift. Cancelling, a payment that waits, a refund,
# restoring and a shop that is away are tried as well. No account, no money.
# Pictures are in out/buy-iphone. Needs a Mac.
# Usage: buy_on_iphone.sh
set -euo pipefail
cd "$(dirname "$0")/../../.."
out="$PWD/out/buy-iphone"
rm -rf "$out"
mkdir -p "$out"

# The test shop does not open in iOS 26.3 to 26.5 (see tool/build_ios.sh), so an
# older one goes first when there is one. Always a new phone, without purchases.
read -r kind system <<<"$(xcrun simctl list -j | python3 -c '
import json, sys
def key(runtime):
    version = [int(n) for n in runtime["version"].split(".")]
    return (not [26, 3] <= version[:2] <= [26, 5], version)
found = json.load(sys.stdin)
system = max((r for r in found["runtimes"] if r["isAvailable"] and r["platform"] == "iOS"), key=key)
kinds = [k["identifier"] for k in system["supportedDeviceTypes"] if k["productFamily"] == "iPhone"]
usual = [k for k in kinds if k.endswith("iPhone-17")]
print((usual or kinds)[-1], system["identifier"])')"
phone="$(xcrun simctl create buy "$kind" "$system")"
echo "$kind with $system"
finish() {
  xcrun simctl shutdown "$phone" >/dev/null 2>&1 || true
  xcrun simctl delete "$phone" >/dev/null 2>&1 || true
}
trap finish EXIT

# The app's own way to the shop, with pretend photos.
(cd apps/app && flutter build ios --simulator --debug --dart-define=ENGINE=fake --dart-define=STORE=real)
same=(-workspace apps/app/ios/Runner.xcworkspace -scheme RunnerUITests -derivedDataPath "$PWD/out/buy-build")
xcodebuild build-for-testing -quiet "${same[@]}" -destination "generic/platform=iOS Simulator" \
  COMPILER_INDEX_STORE_ENABLE=NO >"$out/build.txt" 2>&1 ||
  { grep "error:" "$out/build.txt"; tail -30 "$out/build.txt"; exit 1; }
xcrun simctl bootstatus "$phone" -b >/dev/null

# The test shop sometimes signs a purchase with a certificate that iOS calls
# expired, so a failed test gets a second try.
good=1
TEST_RUNNER_WALK_WORDS="$PWD/apps/app/lib/l10n/app_en.arb" TEST_RUNNER_WALK_PICTURES="$out" \
  xcodebuild test-without-building "${same[@]}" -destination "id=$phone" \
  -only-testing:RunnerUITests/ProTests -parallel-testing-enabled NO \
  -retry-tests-on-failure -test-iterations 2 -collect-test-diagnostics never \
  >"$out/tests.txt" 2>&1 || good=0
grep -E "error:|^WALK|^Test Case .*(passed|failed)" "$out/tests.txt" | cut -c1-300
if [ "$good" = 0 ]; then
  echo "The screen said:"
  sed -n '/ON-THE-SCREEN/,/Path to element/p' "$out/tests.txt" | grep label: | cut -c1-250 | head -80
  echo "::error::Buying Pro failed. The pictures of the way there are kept with this run."
elif grep -q "^Test Case .*failed" "$out/tests.txt"; then
  echo "::warning::A test of buying Pro failed first and passed when it was tried again."
fi
[ "$good" = 1 ]
