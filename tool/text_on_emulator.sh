#!/usr/bin/env bash
# Reads the test gallery with the release build of engine_lab on a connected
# emulator: first in aeroplane mode straight after installing, then for some
# minutes with a network, while ML Kit's usage reports are pushed to go out.
# Usage: text_on_emulator.sh <engine_lab.apk> <minutes>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
minutes="${2:?minutes missing}"
app=app.shuddhify.engine_lab
home="/sdcard/Android/data/$app/files"
mkdir -p out/text
log=out/text/logcat.txt

fail() {
  echo "::error::$1"
  grep -E "TEXT_RUN|AndroidRuntime|FATAL|F DEBUG" "$log" | tail -60 || true
  exit 1
}

# start <query>: opens the reading page.
start() {
  adb shell am force-stop "$app"
  adb shell "am start -W -n $app/.MainActivity --es route '/read-text?$1'"
  sleep 3
  pid="$(adb shell pidof "$app" || true)"
  [ -n "$pid" ] || fail "The app did not start."
}

# Usage reports wait for hours. Ask the system to send them now.
push_reports() {
  adb shell dumpsys jobscheduler "$app" 2>/dev/null | tr -d '\r' |
    grep -oE "JOB #u0a[0-9]+/-?[0-9]+" | sed 's|.*/||' | sort -u | while read -r job; do
    adb shell cmd jobscheduler run -f "$app" "$job" </dev/null || true
  done
}

# wait_for_end <seconds>: the same process must still be there at the end.
wait_for_end() {
  local lines="$1" end=$((SECONDS + $2)) tick=0
  while [ "$(grep -c 'TEXT_RUN finished' "$log" || true)" -lt "$lines" ]; do
    [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
    ! grep -q 'TEXT_RUN failed' "$log" || fail "Reading failed."
    [ "$(adb shell pidof "$app" || true)" = "$pid" ] || fail "The app stopped or restarted."
    tick=$((tick + 1))
    if [ $((tick % 6)) -eq 0 ]; then
      push_reports
      adb shell dumpsys meminfo "$app" | grep -E "TOTAL PSS" || true
    fi
    sleep 5
  done
}

adb install -r "$apk"
adb shell mkdir -p "$home"
adb push testdata/gallery "$home/" | tail -1
adb logcat -G 16M
adb logcat -c
adb logcat >"$log" &
logcat=$!
trap 'kill $logcat 2>/dev/null || true' EXIT

echo "In aeroplane mode, straight after installing"
adb shell cmd connectivity airplane-mode enable
start "bench=1"
wait_for_end 1 1500

echo "With a network, for $minutes minutes"
adb shell cmd connectivity airplane-mode disable
sleep 10
start "minutes=$minutes"
wait_for_end 2 $((minutes * 60 + 300))

adb pull "$home/." out/text/files >/dev/null 2>&1 || true
rm -rf out/text/files/gallery
grep "TEXT_RUN" "$log"
echo "What the usage reports did:"
grep -E "Transport|CctTransport|SafeLogging|Executor|INTERNET|JobInfoScheduler" "$log" | cut -c1-220 | sed -E 's/^[0-9-]+ [0-9:.]+ +[0-9]+ +[0-9]+ //' | sort | uniq -c | sort -rn | head -40 || true
if grep -E "FATAL EXCEPTION|Fatal signal" -A3 "$log" | grep -q "$app"; then fail "The app crashed."; fi
python3 tool/score_text.py out/text/files/read-*.jsonl
