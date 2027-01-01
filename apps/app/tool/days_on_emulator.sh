#!/usr/bin/env bash
# Fourteen days with the real app, and a month with its bin, in one hour on a connected
# emulator with Android 14 or later. See days_on_emulator.py. Draw the gallery first:
# testdata/make_gallery.py. Pictures and the log are in out/days.
# A workflow of your own on a branch can start it. On GitHub it also prints the pictures
# into the log, as walk_on_emulator.sh does.
# With "week" it is the first week of January 2027 and the days around Lohri (B82),
# which Android 11 can do too, in English or in Hindi.
# Usage: days_on_emulator.sh [pro | week | week-hindi]
set -euo pipefail
cd "$(dirname "$0")/../../.."
python="${PYTHON:-python3}" # with Pillow
out="$PWD/out/days"
rm -rf "$out"
mkdir -p "$out"
"$python" apps/app/tool/small_gallery.py testdata "$PWD/out/days-first"
case "${1:-}" in
  pro) how=(--pro) ;;
  week) how=(--week) ;;
  week-hindi) how=(--week --hindi) ;;
  *) how=() ;;
esac
drawn=()
case "${1:-}" in week*) drawn=(--week) ;; esac
"$python" apps/app/tool/days_gallery.py "$PWD/out/days-later" "${drawn[@]}"
apk=apps/app/build/app/outputs/flutter-apk/app-release.apk
(cd apps/app && flutter build apk --release --target-platform android-x64 -t tool/days_app.dart \
  "--dart-define=PRO=$([ "${1:-}" = pro ] && echo true || echo false)" \
  "--dart-define=LANGUAGE=$([ "${1:-}" = week-hindi ] && echo hi || echo en)")
adb wait-for-device
bash tool/adb_root.sh
adb install -r "$apk"
code=0
"$python" apps/app/tool/days_on_emulator.py "$PWD/out/days-first" "$PWD/out/days-later" "$out" \
  "${how[@]}" || code=$?
if [ -n "${GITHUB_ACTIONS:-}" ]; then "$python" apps/app/tool/pictures_to_log.py "$out"; fi
exit "$code"
