#!/usr/bin/env bash
# Gives GitHub's machine the newest Android command line tools, for emulators with
# Android 17. Older ones do not understand its version, 37.0, and the emulator then
# takes it for Android 1.5.
# https://github.com/ReactiveCircus/android-emulator-runner/issues/482
set -euo pipefail
tools="$ANDROID_HOME/cmdline-tools"
echo "Before: $("$tools/latest/bin/sdkmanager" --version)"
(yes || true) | "$tools/latest/bin/sdkmanager" --install "cmdline-tools;latest" >/dev/null
# It cannot replace itself while it runs, so it puts the new ones beside the old.
if [ -d "$tools/latest-2" ]; then
  rm -rf "$tools/latest"
  mv "$tools/latest-2" "$tools/latest"
fi
echo "Now: $("$tools/latest/bin/sdkmanager" --version)"
echo "Images of Android 17:"
"$tools/latest/bin/sdkmanager" --list 2>/dev/null | grep -oE 'system-images;android-37[^ ]*x86_64' | sort -u
