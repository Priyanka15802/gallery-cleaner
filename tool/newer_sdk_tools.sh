#!/usr/bin/env bash
# Gives GitHub's machine newer Android command line tools, for emulators with
# Android 17. Older ones do not understand its version, 37.0, and the emulator then
# takes it for a very old Android.
# https://github.com/ReactiveCircus/android-emulator-runner/issues/482
set -euo pipefail
tools="$ANDROID_HOME/cmdline-tools"
manager="$tools/latest/bin/sdkmanager"
echo "Before: $("$manager" --version)"
"$manager" --list 2>/dev/null >/tmp/packages.txt || true
grep -oE '^ *(cmdline-tools;[^ ]+|emulator|system-images;android-3[67][^ ]*x86_64) .*' /tmp/packages.txt | cut -c1-120 | sort -u
# Not "latest": since version 23 that is another program with other options.
version=22.0
yes 2>/dev/null | "$manager" --install "cmdline-tools;$version" >/dev/null || true
[ -x "$tools/$version/bin/avdmanager" ] || { echo "::error::cmdline-tools $version did not arrive."; exit 1; }
rm -rf "$tools/latest"
mv "$tools/$version" "$tools/latest"
echo "Now: $("$manager" --version)"
