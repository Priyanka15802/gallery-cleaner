# shellcheck shell=bash
# For the scripts that work with a connected emulator.

# press <button>: finds it on the emulator's screen by its name.
press() {
  local spot
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || return 1
  spot="$(adb shell cat /sdcard/screen.xml | python3 -c '
import re, sys
for node in re.findall(r"<node [^>]*>", sys.stdin.read()):
    if re.search(r"(content-desc|text)=\"%s\"" % sys.argv[1], node):
        l, t, r, b = map(int, re.search(r"bounds=\"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node).groups())
        print((l + r) // 2, (t + b) // 2)
        break
' "$1")"
  [ -n "$spot" ] || return 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
}
