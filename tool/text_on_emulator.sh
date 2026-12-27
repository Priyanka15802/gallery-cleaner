#!/usr/bin/env bash
# Reads the test gallery with the release build of engine_lab on a connected
# emulator: once in aeroplane mode straight after installing, then for some
# minutes with a network, while the usage reports of ML Kit are pushed to go
# out. They must fail quietly. Needs an emulator image that allows root.
# Usage: text_on_emulator.sh <engine_lab.apk> <minutes>
set -euo pipefail
cd "$(dirname "$0")/.."
apk="${1:?apk missing}"
minutes="${2:?minutes missing}"
app=app.shuddhify.engine_lab
home="/data/user/0/$app/files/text-run"
out=out/text
log="$out/logcat.txt"
mkdir -p "$out"
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || { echo "::error::This is not an emulator."; exit 1; }

fail() {
  echo "::error::$1"
  grep -aE "TEXT_RUN|FATAL|F DEBUG| ${pid:-none} " "$log" | tail -60 | cut -c1-300 || true
  exit 1
}

# start <minutes>: opens the lab app, which reads when it finds that file.
start() {
  adb logcat -c
  adb shell am force-stop "$app"
  adb shell "echo $1 > $home/minutes.txt; chown -R $owner:$owner $home; restorecon -R $home"
  adb shell am start -W -n "$app/.MainActivity" >/dev/null
  sleep 2
  pid="$(adb shell pidof "$app" || true)"
  [ -n "$pid" ] || fail "The app did not start."
}

# Usage reports wait for a day. Ask the system to send them now.
push_reports() {
  local jobs job
  jobs="$(adb shell dumpsys jobscheduler "$app" | grep -oE 'JOB #u0a[0-9]+/-?[0-9]+' | sed 's|.*/||' | sort -u || true)"
  for job in $jobs; do
    adb shell cmd jobscheduler run -f "$app" "$job" >/dev/null || true
  done
}

# wait_for_end <seconds>: the same process must be there all the time.
wait_for_end() {
  local end=$((SECONDS + $1)) next=$((SECONDS + 60))
  until adb logcat -d -s flutter >"$log" && grep -aq "TEXT_RUN finished" "$log"; do
    ! grep -aq "TEXT_RUN failed" "$log" || fail "Reading failed."
    [ "$SECONDS" -lt "$end" ] || fail "It did not finish in time."
    [ "$(adb shell pidof "$app" || true)" = "$pid" ] || fail "The app stopped or restarted."
    if [ "$SECONDS" -ge "$next" ]; then
      push_reports
      adb shell dumpsys meminfo "$app" | grep "TOTAL PSS" || true
      next=$((SECONDS + 60))
    fi
    sleep 5
  done
  adb logcat -d >"$log"
  grep -a "TEXT_RUN" "$log"
  ! grep -aE "FATAL EXCEPTION|Fatal signal" -A3 "$log" | grep -q "$app" || fail "The app crashed."
}

adb install -r "$apk"
bash tool/adb_root.sh
adb logcat -G 16M
owner="$(adb shell stat -c %u "/data/user/0/$app")"
adb shell mkdir -p "$home"
adb push testdata/gallery "$home/" | tail -1
adb push out/other "$home/" | tail -1

echo "In aeroplane mode, straight after installing"
adb shell cmd connectivity airplane-mode enable
start 0
wait_for_end 1500
adb pull "$home/read.jsonl" "$out/read.jsonl"
adb pull "$home/other.jsonl" "$out/other.jsonl"
python3 tool/text_lines_for_now.py

echo "With a network, for $minutes minutes"
adb shell cmd connectivity airplane-mode disable
sleep 10
start "$minutes"
wait_for_end $((minutes * 60 + 120))
refused="$(grep -ac "missing INTERNET permission" "$log" || true)"
echo "$refused usage reports were refused by the system."
[ "$refused" -gt 0 ] || fail "No usage report was tried, so nothing was proved about them."

python3 tool/score_text.py "$out/read.jsonl"
