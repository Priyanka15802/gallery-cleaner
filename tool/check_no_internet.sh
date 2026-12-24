#!/usr/bin/env bash
# Fails if a release APK is able to use the internet. This is our main promise.
# Usage: check_no_internet.sh <file.apk>
set -euo pipefail
apk="${1:?apk missing}"
aapt="$(find "${ANDROID_HOME:?ANDROID_HOME is not set}/build-tools" -name aapt2 -type f | sort -V | tail -1)"
permissions="$("$aapt" dump permissions "$apk")"
echo "$permissions"
if grep -qE "android\.permission\.INTERNET('|\"|$)" <<<"$permissions"; then
  echo "::error::The app asks for internet access. Remove it before merging."
  exit 1
fi
echo "Good: this app cannot use the internet."
