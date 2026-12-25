#!/usr/bin/env bash
# Gives adb root access to a connected emulator. Right after an installation it
# sometimes closes the connection ("unable to connect for root"), so this tries again.
set -uo pipefail
for _ in 1 2 3 4 5; do
  if adb root; then
    sleep 3
    adb wait-for-device
    exit 0
  fi
  sleep 5
  adb wait-for-device
done
echo "::error::The emulator does not give root access."
exit 1
