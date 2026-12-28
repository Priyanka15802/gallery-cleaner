#!/usr/bin/env bash
# Fourteen days with the real app, and a month with its bin, in one hour on a connected
# emulator with Android 14 or later. See days_on_emulator.py. Draw the gallery first:
# testdata/make_gallery.py. Pictures and the log are in out/days.
# A workflow of your own on a branch can start it. On GitHub it also prints the pictures
# into the log, as walk_on_emulator.sh does.
# Usage: days_on_emulator.sh [pro]
set -euo pipefail
cd "$(dirname "$0")/../../.."
python="${PYTHON:-python3}" # with Pillow
out="$PWD/out/days"
rm -rf "$out"
mkdir -p "$out"
"$python" apps/app/tool/small_gallery.py testdata "$PWD/out/days-first"
"$python" apps/app/tool/days_gallery.py "$PWD/out/days-later"
apk=apps/app/build/app/outputs/flutter-apk/app-release.apk
(cd apps/app && flutter build apk --release --target-platform android-x64 -t tool/days_app.dart \
  "--dart-define=PRO=$([ "${1:-}" = pro ] && echo true || echo false)")
adb wait-for-device
bash tool/adb_root.sh
adb install -r "$apk"
code=0
"$python" apps/app/tool/days_on_emulator.py "$PWD/out/days-first" "$PWD/out/days-later" "$out" \
  ${1:+--pro} || code=$?
if [ -n "${GITHUB_ACTIONS:-}" ]; then "$python" apps/app/tool/pictures_to_log.py "$out"; fi
exit "$code"
