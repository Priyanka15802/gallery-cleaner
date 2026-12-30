# shellcheck shell=bash
# For the scripts that use the real app on a connected emulator by its buttons, like a person.
# The script that reads this has set $app and $out, and has the functions wait_for
# <what> <seconds> <command...> and fail <why>. Counting the phone's bin needs root.

start_app() { adb shell am start -W -n "$app/gallery.cleaner.app.MainActivity" >/dev/null; }
# The app's screen.
look() {
  adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 \
    && adb shell cat /sdcard/screen.xml >"$out/screen.xml" 2>/dev/null
}
on_screen() { python3 tool/app_screen.py "$@" <"$out/screen.xml"; }
shows() { look && on_screen find "$1" >/dev/null; }
is_on() { look && on_screen is_on "$1"; }
picture() { adb exec-out screencap -p >"$out/$1.png" || true; }
tap_it() {
  local spot
  look && spot="$(on_screen "$1" "$2")" || return 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
  sleep 1
}
tap() { wait_for "\"$1\" on the screen" 60 tap_it find "$1"; }
# scroll <up|down>: towards that end of the page.
scroll() {
  local width height
  IFS=x read -r width height <<<"$(adb shell wm size | tail -1 | tr -d '\r' | sed 's/.*: //')"
  if [ "$1" = down ]; then
    adb shell input swipe $((width / 2)) $((height * 7 / 10)) $((width / 2)) $((height * 3 / 10)) 400
  else
    adb shell input swipe $((width / 2)) $((height * 3 / 10)) $((width / 2)) $((height * 7 / 10)) 400
  fi
  sleep 1
}
# tap_below <button>: the same for one that may stand further down the page.
tap_below() { wait_for "\"$1\" further down" 90 tap_or_scroll "$1"; }
tap_or_scroll() { tap_it find "$1" && return 0; scroll down; return 1; }
back() { adb shell input keyevent KEYCODE_BACK; sleep 1; }
app_is_in_front() { adb shell dumpsys window | grep mCurrentFocus | grep "$app/" >/dev/null; }
# Presses yes if the phone itself asks something. The app must have asked for it.
say_yes() {
  local spot
  app_is_in_front && return 0
  look && spot="$(python3 tool/find_button.py yes <"$out/screen.xml")" || return 0
  # shellcheck disable=SC2086
  adb shell input tap $spot
}
# after_yes <command...>: true once the command is, and answers the phone until then.
after_yes() { "$@" && return 0; say_yes; return 1; }

# How many images the phone itself has in its bin. It gives them such a name.
in_phones_bin() { adb shell "find /data/media/0/ -name '.trashed-*' | wc -l" | tr -d '\r '; }
