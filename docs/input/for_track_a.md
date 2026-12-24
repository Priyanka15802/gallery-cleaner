# Problems found in Track A's folders

One line each: the date, where it is, and what a person would see. Track A checks each report, fixes the ones that are right, and ticks them.

- [ ] 25 Dec 2026, text reading (a warning, nothing is wrong yet): the privacy page says the app reports nothing to anyone. Google's ML Kit sends usage figures to Google where it has internet (developers.google.com/ml-kit/android-data-disclosure and ios-data-disclosure). On iPhone, please use Apple's own Vision instead, or the page would be untrue.
- [x] 25 Dec 2026, `restoreFromBin` (a warning, nothing is wrong yet): the app remembers the ids it moved and asks for all of them. Some may be gone, because the phone deleted them after 30 days or another app brought them back. Please put those in `failedIds` and still restore the rest.
- [ ] 25 Dec 2026, `tool/build_ios.sh` (a request, nothing is wrong): please also run the app's iPhone tests, so that buying Pro is tried in Apple's local test shop. After the build: `cd apps/app/ios && xcodebuild test -project Runner.xcodeproj -scheme Runner -only-testing:RunnerTests -destination 'platform=iOS Simulator,name=<an iPhone on that Mac>'`. The tests in `RunnerTests.swift` have never been compiled, because Track B has no Mac. Send any failure back to Track B.
