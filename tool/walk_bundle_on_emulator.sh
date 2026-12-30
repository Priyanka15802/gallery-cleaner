#!/usr/bin/env bash
# Walks the app out of a bundle for Google Play on a connected emulator, by its buttons and as
# a new person does: the first screen, the phone's question, the search, a No and a Yes to the
# move, everything back out of the bin, and one image deleted for good. Follows
# apps/app/integration_test/walk_test.dart, which builds an app of its own and so says nothing
# about a bundle. Deletes images and the app's data, so it refuses to run on a real phone.
# Needs an emulator image that allows root.
# Usage: walk_bundle_on_emulator.sh <file.aab>
set -euo pipefail
cd "$(dirname "$0")/.."
bundle="${1:?bundle missing}"
app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
data="/data/user/0/$app"
out="out/walk_bundle"
mkdir -p "$out"

fail() {
  echo "::error::$1"
  adb logcat -d >"$out/logcat.txt" || true
  picture failed
  echo "The screen says:"
  if look; then on_screen all || true; fi
  grep -aE "FATAL|F DEBUG|AndroidRuntime|ANR in| E flutter|Killing.*$app|Start proc.*$app" "$out/logcat.txt" | tail -40 | cut -c1-300 || true
  exit 1
}
# wait_for <what> <seconds> <command...>
wait_for() {
  local what="$1" end=$((SECONDS + $2))
  shift 2
  until "$@"; do
    [ "$SECONDS" -lt "$end" ] || fail "Waited in vain: $what."
    sleep 1
  done
}
# shellcheck source=tool/press.sh
source tool/press.sh
# shellcheck source=tool/by_buttons.sh
source tool/by_buttons.sh
words() { python3 tool/app_screen.py say apps/app/lib/l10n/app_en.arb "$@"; }

# What the engine has written down. Read only, because a file made by root would lock the app out.
db() { adb shell "[ ! -s $data/no_backup/scan.db ] || sqlite3 -readonly $data/no_backup/scan.db" <<<"$1" 2>/dev/null | tr -d '\r' || true; }
says() { [ "$(db "$1")" = "$2" ]; }
in_bin() { says 'SELECT count(*) FROM bin WHERE moved = 1;' "$1"; }
has_begun() { [ "$(db 'SELECT count(*) FROM images WHERE finished = 1;')" -ge 1 ] 2>/dev/null; }
on_phone() { adb shell content query --uri content://media/external/images/media --projection _id | grep -c '^Row' || true; }
listed() { [ "$(on_phone)" -ge "$total" ]; }
copy() { adb push "$out/gallery/." /sdcard/ >"$out/push.txt" 2>&1; }
# Presses this button in the phone's own question.
answer() {
  local spot
  look && spot="$(python3 tool/find_button.py "$1" <"$out/screen.xml")" || return 1
  # shellcheck disable=SC2086
  adb shell input tap $spot
}
# From the button at the bottom, through the app's own question, to that of the phone.
ask_to_move() {
  # "Move to bin", or "Move 51 of 77" while more are ticked than go in one move (B77).
  tap "Move *"
  wait_for "the app's own question" 20 shows "$(words cancel)"
  sleep 1
  tap "$(words reviewMove)"
}

bash tool/install_bundle.sh "$bundle"
bash tool/adb_root.sh
adb logcat -G 16M
adb logcat -c
adb shell svc power stayon true
adb shell settings put system screen_off_timeout 2147483647
# As tall as the emulator allows, so that nothing has to be scrolled into sight.
adb shell wm size 480x1280
adb shell wm density 120
python3 apps/app/tool/small_gallery.py testdata "$out/gallery"
total="$(find "$out/gallery" -type f | wc -l)"
wait_for "copying the images" 120 copy
rm -r "$out/gallery"
list_images
wait_for "the phone to list them" 180 listed
total="$(on_phone)"

echo "== The first start"
start_app
wait_for "the first screen" 60 shows "$(words welcomeButton)"
picture welcome
tap "$(words welcomeButton)"
tap "$(words permissionButton)"
wait_for "the search to begin" 120 after_yes has_begun
wait_for "the app to come back" 30 app_is_in_front
start=$SECONDS
wait_for "the end of the search" 1200 shows "$(words scanNothingMoves)"
says 'SELECT count(*) FROM images WHERE finished = 1;' "$total" || fail "Not every image was read."
echo "The search of $total images ended after $((SECONDS - start)) s more"
picture shelves

echo "== No, and then yes"
picks="$(db "SELECT count(*) FROM images WHERE ticked = 1 AND shelf = 'goodMorning';")"
[ "$picks" -gt 5 ] || fail "Only $picks good-morning images are ticked."
tap "$(words shelfGoodMorning)"
wait_for "$picks ticks" 30 shows "$(words reviewPicked "$picks")"
picture good-morning
# The first clean takes up to 51 in one move without Pro, and the button says so.
now="$(look && on_screen all | sed -n 's/.*Move \([0-9]*\) of [0-9]*.*/\1/p' | head -1)"
now="${now:-$picks}"
echo "$picks are ticked, and $now go in the first move"
ask_to_move
wait_for "the phone's question" 60 answer no
wait_for "the app to come back" 30 app_is_in_front
wait_for "$picks ticks after No" 30 shows "$(words reviewPicked "$picks")"
[ "$(in_phones_bin)" = 0 ] || fail "Something was moved after No."
sleep 5 # What the app says about it lies over the button for a moment.
ask_to_move
wait_for "$now in the bin" 120 after_yes in_bin "$now"
wait_for "the app to come back" 30 app_is_in_front
wait_for "the app to say so" 30 shows "$(words binHolds "$now")"
[ "$(in_phones_bin)" = "$now" ] || fail "The phone has $(in_phones_bin) images in its bin and not $now."
picture moved

echo "== All come back"
if shows "$(words backToShelves)"; then
  tap "$(words backToShelves)"
else
  # Done leads on to the rest, and the shelf lies below it.
  back
  back
fi
tap "$(words binTitle)"
tap "$(words binRestoreAll)"
wait_for "an empty bin" 120 after_yes in_bin 0
wait_for "the app to come back" 30 app_is_in_front
wait_for "the app to say so" 30 shows "$(words binNothing)"
[ "$(in_phones_bin)" = 0 ] && [ "$(on_phone)" = "$total" ] || fail "Not every image is back."
back

echo "== One is ticked by hand and deleted for good"
tap "$(words shelfGoodMorning)"
wait_for "the shelf" 30 shows "$(words imageFrom)"
# Copies whose best one was away can be ticked now.
if shows "$(words reviewUntickAll)"; then tap "$(words reviewUntickAll)"; fi
wait_for "a tap on an image" 30 tap_it tile "$(words imageFrom)"
wait_for "one tick" 30 shows "$(words reviewPicked 1)"
ask_to_move
wait_for "one in the bin" 120 after_yes in_bin 1
wait_for "the app to come back" 30 app_is_in_front
tap "$(words binEmptyNow)"
wait_for "an empty bin" 120 after_yes in_bin 0
wait_for "the app to come back" 30 app_is_in_front
wait_for "the app to say so" 30 shows "$(words binFreed)"
[ "$(in_phones_bin)" = 0 ] && [ "$(on_phone)" = $((total - 1)) ] || fail "The phone lists $(on_phone) images and not $((total - 1))."
picture emptied

adb logcat -d >"$out/logcat.txt"
if grep -aE "FATAL EXCEPTION|Fatal signal|ANR in" -A3 "$out/logcat.txt" | grep -aq "$app"; then fail "The app crashed."; fi
if grep -aqE "while scanning the gallery|while finishing a search|while noting that" "$out/logcat.txt"; then
  fail "The engine threw an error."
fi
echo "Good: the app out of the bundle searched, moved, brought back and deleted as it should."
