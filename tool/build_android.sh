#!/usr/bin/env bash
# Builds an installable test APK for each app that exists. Output goes to out/. In these a
# search goes on behind other apps, which the store bundle cannot do yet (release_common.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p out
for app in app engine_lab; do
  dir="apps/$app"
  if [ ! -d "$dir/android" ]; then
    echo "Skipping $app: it has not been created yet."
    continue
  fi
  (cd "$dir" && flutter pub get && flutter build apk --release --target-platform android-arm,android-arm64 \
    -P searchBehind=true)
  apk="$dir/build/app/outputs/flutter-apk/app-release.apk"
  bash tool/check_no_internet.sh "$apk"
  cp "$apk" "out/$app-android.apk"
done
