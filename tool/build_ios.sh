#!/usr/bin/env bash
# Builds each app that exists for the iPhone simulator. No Apple account needed.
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
