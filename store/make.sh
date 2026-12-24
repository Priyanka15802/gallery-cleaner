#!/usr/bin/env bash
# Writes everything in store/ready again. Run it after a new name, a new icon
# or a changed screen. Needs Flutter.
set -euo pipefail
cd "$(dirname "$0")/../apps/app"
flutter pub get
dart run tool/brand.dart
dart run tool/store_texts.dart
flutter test tool/store_pictures.dart
echo "Done. Look at the pictures in store/ready before you commit them."
