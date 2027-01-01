#!/usr/bin/env bash
# How long a person waits after Move on a shelf of 3,000 images, on a connected emulator.
# See move_time.py. Pictures are in out/days.
<<<<<<< HEAD
# Usage: move_time.sh [how many]
=======
# Usage: move_time.sh [how many different ones, each of them there twice]
>>>>>>> claude/b-82-first-week
set -euo pipefail
cd "$(dirname "$0")/../../.."
python="${PYTHON:-python3}"
out="$PWD/out/days"
rm -rf "$out"
mkdir -p "$out"
<<<<<<< HEAD
python3 tool/many_images.py "$out/many.tar" "${1:-3000}"
=======
python3 tool/many_images.py "$out/many.tar" "${1:-1500}"
>>>>>>> claude/b-82-first-week
apk=apps/app/build/app/outputs/flutter-apk/app-release.apk
for pro in false true; do
  (cd apps/app && flutter build apk --release --target-platform android-x64 -t tool/days_app.dart \
    --dart-define=TIMES=true "--dart-define=PRO=$pro")
  cp "$apk" "$out/$pro.apk"
done
adb wait-for-device
bash tool/adb_root.sh
code=0
"$python" apps/app/tool/move_time.py "$out/many.tar" "$out/false.apk" "$out/true.apk" "$out" ||
  code=$?
rm -f "$out"/*.apk "$out/many.tar"
if [ -n "${GITHUB_ACTIONS:-}" ]; then "$python" apps/app/tool/pictures_to_log.py "$out"; fi
exit "$code"
