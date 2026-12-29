#!/usr/bin/env bash
# Reads the drawn cards of C37 with Android's real reader, in the release build
# of engine_lab on a connected emulator, in aeroplane mode. engine_lab reads every
# file in its folder "other" with readText and seesUnreadWriting.
# Usage: on_emulator.sh <engine_lab.apk> <folder from phone_files.py>
# TRIAL, if set, is C43's way of reading as JSON, for example {"maxPixels": 3200000}
# or {"latin": true}: every image is then read once, timed (text_run.dart).
set -euo pipefail
cd "$(dirname "$0")/../.."
apk="${1:?apk missing}"
files="${2:?folder missing}"
app=app.shuddhify.engine_lab
home="/data/user/0/$app/files/text-run"
out=out/cards
log="$out/logcat.txt"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  adb logcat -d >"$log" || true
  grep -aE "TEXT_RUN|FATAL|F DEBUG" "$log" | tail -60 | cut -c1-300 || true
  exit 1
}

adb install -r "$apk"
bash tool/adb_root.sh
adb logcat -G 16M
owner="$(adb shell stat -c %u "/data/user/0/$app")"
adb shell mkdir -p "$home/gallery"
adb push "$files/other" "$home/" | tail -1
if [ -n "${TRIAL:-}" ]; then
  printf '%s' "$TRIAL" >"$out/trial.json"
  adb push "$out/trial.json" "$home/trial.json"
fi
adb shell cmd connectivity airplane-mode enable
adb logcat -c
adb shell am force-stop "$app"
adb shell "echo 0 > $home/minutes.txt; chown -R $owner:$owner $home; restorecon -R $home"
adb shell am start -W -n "$app/.MainActivity" >/dev/null
sleep 2
pid="$(adb shell pidof "$app" || true)"
[ -n "$pid" ] || fail "The app did not start."
end=$((SECONDS + ${READ_SECONDS:-4200}))
next=$((SECONDS + 120))
until adb logcat -d -s flutter >"$log" && grep -aq "TEXT_RUN read .* in other scripts" "$log"; do
  ! grep -aq "TEXT_RUN failed" "$log" || fail "Reading failed."
  [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
  [ "$(adb shell pidof "$app" || true)" = "$pid" ] || fail "The app stopped or restarted."
  if [ "$SECONDS" -ge "$next" ]; then
    echo "Still reading after $SECONDS s"
    next=$((SECONDS + 120))
  fi
  sleep 10
done
grep -a "TEXT_RUN" "$log"
adb pull "$home/other.jsonl" "$out/android.jsonl"
echo "$(wc -l <"$out/android.jsonl") lines read on Android"
