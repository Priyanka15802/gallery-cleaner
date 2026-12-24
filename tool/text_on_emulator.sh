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
home="/data/user/0/$app/files"
mkdir -p out/text
log=out/text/logcat.txt

fail() {
  echo "::error::$1"
  grep -aE "TEXT_RUN|FATAL|F DEBUG| ${pid:-none} " "$log" | grep -avE "ComponentDiscovery: +.*at " | tail -80 || true
  exit 1
}

# start <settings>: opens the lab app, which reads the images when it finds the file.
start() {
  adb shell am force-stop "$app"
  adb shell "echo '$1' > $home/text-run.txt; chown -R $owner:$owner $home; restorecon -R $home"
  adb shell am start -W -n "$app/.MainActivity"
  sleep 3
  pid="$(adb shell pidof "$app" || true)"
  [ -n "$pid" ] || fail "The app did not start."
  sleep 20
  grep -aq "TEXT_RUN" "$log" || fail "The app started, but not the reading."
}

# Usage reports wait for hours. Ask the system to send them now.
push_reports() {
  local jobs job
  jobs="$(adb shell dumpsys jobscheduler "$app" | grep -oE 'JOB #u0a[0-9]+/-?[0-9]+' | sed 's|.*/||' | sort -u || true)"
  for job in $jobs; do
    adb shell cmd jobscheduler run -f "$app" "$job" || true
  done
}

# wait_for_end <finished runs> <seconds>: the same process must still be there.
wait_for_end() {
  local runs="$1" end=$((SECONDS + $2)) tick=0
  while [ "$(grep -ac 'TEXT_RUN finished' "$log" || true)" -lt "$runs" ]; do
    [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
    ! grep -aq 'TEXT_RUN failed' "$log" || fail "Reading failed."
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
# The app's own folder, which needs an emulator image that allows root.
adb root
adb wait-for-device
owner="$(adb shell stat -c %u "/data/user/0/$app")"
adb shell mkdir -p "$home"
adb push testdata/gallery "$home/" | tail -1
adb logcat -G 16M
adb logcat -c
adb logcat >"$log" &
logcat=$!

# Everything that was read, and what the app said, also after a failure.
collect() {
  kill "$logcat" 2>/dev/null || true
  mkdir -p out/text/files
  for file in $(adb shell ls "$home" | tr -d '\r' | grep '^read-' || true); do
    adb pull "$home/$file" out/text/files/ >/dev/null || true
  done
  grep -a "TEXT_RUN" "$log" || true
  echo "READ_TEXT $(tar cJ -C out/text/files . | base64 -w0)"
  echo "What the usage reports did:"
  grep -aE "Transport|Executor|INTERNET" "$log" | cut -c34-200 |
    sed -E 's/[0-9]{2,}/N/g' | sort | uniq -c | sort -rn | head -40 || true
}
trap collect EXIT

echo "In aeroplane mode, straight after installing"
adb shell cmd connectivity airplane-mode enable
start "bench=1"
wait_for_end 1 1500

echo "With a network, for $minutes minutes"
adb shell cmd connectivity airplane-mode disable
sleep 10
start "minutes=$minutes"
wait_for_end 2 $((minutes * 60 + 300))

if grep -aE "FATAL EXCEPTION|Fatal signal" -A3 "$log" | grep -q "$app"; then fail "The app crashed."; fi
collect
trap - EXIT
python3 tool/score_text.py out/text/files/read-*.jsonl
