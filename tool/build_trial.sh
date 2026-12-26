#!/usr/bin/env bash
# Builds both apps for a real iPhone, without a signature, and packs them with a small
# Xcode project that signs them: out/iphone-trial.zip. Runs on GitHub's Mac. The owner's
# Mac needs only Xcode: docs/input/launch/iphone_trial.md.
set -euo pipefail
cd "$(dirname "$0")/.."
. tool/release_common.sh
stop() { echo "::error::$1"; exit 1; }

version="$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' apps/app/pubspec.yaml)"
number="$(git rev-list --count HEAD)"
folder="$PWD/out/iphone-trial"
rm -rf "$folder" "$folder.zip"
mkdir -p "$folder/tool"

for app in app engine_lab; do
  # The phone's own photos, but a pretend shop: Apple's has nothing to sell to a free team.
  defines=()
  [ "$app" != app ] || defines=(--dart-define=ENGINE=real --dart-define=STORE=fake)
  (cd "apps/$app" && flutter pub get && flutter build ios --release --no-codesign \
    --build-name="$version" --build-number="$number" ${defines[@]+"${defines[@]}"})
  built="apps/$app/build/ios/iphoneos/Runner.app"
  lipo "$built/Runner" -verify_arch arm64 || stop "$app is not built for an iPhone."
  if grep -rliE 'MLKit|GoogleDataTransport' "$built"; then stop "ML Kit is in the iPhone build of $app."; fi
  mkdir -p "$folder/$app"
  ditto "$built" "$folder/$app/Runner.app"
done

cp tool/iphone_trial/put_in_app.sh "$folder/tool/"
python3 tool/iphone_trial/make_project.py "$folder" "$app_id" "$version" "$number" \
  "$(brand name)=app" "Engine Lab=engine_lab"
{
  echo "$(brand name) $version, number $number, for trying on your own iPhone"
  echo "Built from https://github.com/${GITHUB_REPOSITORY:-Priyanka15802/gallery-cleaner}/commit/$(git rev-parse HEAD)"
  echo "The steps: https://github.com/Priyanka15802/gallery-cleaner/blob/main/docs/input/launch/iphone_trial.md"
} >"$folder/READ ME.txt"
ditto -c -k --norsrc --keepParent "$folder" "$folder.zip"
echo "Ready: out/iphone-trial.zip, $(du -h "$folder.zip" | cut -f1)"
