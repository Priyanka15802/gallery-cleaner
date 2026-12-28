#!/usr/bin/env bash
# Installs the app on a connected emulator as Google Play does: out of the bundle, in the
# parts that fit this phone. They are signed with the public test key, because only Google
# has the real one. Then looks whether the phone knows the permissions of a search behind
# other apps, and none for the internet.
# Usage: install_bundle.sh <file.aab>
set -euo pipefail
bundle="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
cd "$(dirname "$0")/.."
stop() { echo "::error::$1"; exit 1; }
[ "$(adb shell getprop ro.boot.qemu | tr -d '\r')" = 1 ] \
  || [ "$(adb shell getprop ro.kernel.qemu | tr -d '\r')" = 1 ] \
  || stop "This is not an emulator."
app="$(python3 -c 'import json; print(json.load(open("brand/brand.json"))["appId"])')"
tool="$(bash tool/bundletool.sh)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo "The bundle: $(basename "$bundle"), SHA-256 $(sha256sum "$bundle" | cut -d' ' -f1)"
java -jar "$tool" build-apks --bundle="$bundle" --output="$work/app.apks" \
  --ks=tool/test.keystore --ks-pass=pass:android --ks-key-alias=test --key-pass=pass:android
java -jar "$tool" install-apks --apks="$work/app.apks" --adb="$(command -v adb)"

parts="$(adb shell pm path "$app" | tr -d '\r')"
echo "$parts"
[ "$(wc -l <<<"$parts")" -gt 1 ] || stop "The app is in one piece, so it is not what Google Play would install."
asks="$(adb shell dumpsys package "$app" | tr -d '\r' | sed -n '/requested permissions:/,/install permissions:/p')"
for name in FOREGROUND_SERVICE FOREGROUND_SERVICE_DATA_SYNC WAKE_LOCK; do
  grep -qE "android\.permission\.$name(:|$)" <<<"$asks" || stop "The installed app does not ask for $name."
done
if grep -qE "android\.permission\.INTERNET(:|$)" <<<"$asks"; then stop "The installed app asks for the internet."; fi
echo "Installed out of the bundle, with the three permissions and without the internet."
