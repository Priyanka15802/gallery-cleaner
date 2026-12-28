#!/usr/bin/env bash
# Prints the path of Google's bundletool, and downloads it first if it is not there yet.
# Usage: java -jar "$(bash tool/bundletool.sh)" ...
set -euo pipefail
version=1.18.3
# Google publishes no checksum, so this one was taken from the file on 27 December 2026.
sha=a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29
folder="${TMPDIR:-/tmp}/bundletool-$version"
jar="$folder/bundletool.jar"
right() { echo "$sha  $1" | shasum -a 256 -c - >/dev/null 2>&1; }
if ! right "$jar"; then
  mkdir -p "$folder"
  curl -fsSL --retry 3 -o "$jar.new" \
    "https://github.com/google/bundletool/releases/download/$version/bundletool-all-$version.jar"
  right "$jar.new" || { echo "::error::This is not the bundletool that we know." >&2; exit 1; }
  mv "$jar.new" "$jar"
fi
echo "$jar"
