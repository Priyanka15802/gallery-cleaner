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
  ditto -c -k --keepParent "$dir/build/ios/iphonesimulator/Runner.app" "out/$app-iphone-simulator.zip"
done
