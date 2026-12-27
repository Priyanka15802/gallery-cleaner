#!/usr/bin/env bash
# Films the app again into out/film: for chats, for YouTube and for the App
# Store, each in English, Hindi and Marathi. Run it after a changed screen.
# Needs Flutter and ffmpeg, and about five minutes.
set -euo pipefail
cd "$(dirname "$0")/../apps/app"
command -v ffmpeg >/dev/null || { echo "ffmpeg is missing."; exit 1; }
flutter pub get
dart run tool/brand.dart
flutter test -j 3 tool/film_en.dart tool/film_hi.dart tool/film_mr.dart
echo "Done. Watch every film in out/film before you send it anywhere."
