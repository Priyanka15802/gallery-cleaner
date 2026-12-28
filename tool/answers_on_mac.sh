#!/usr/bin/env bash
# Tests `Answer.swift`, which waits for the photo library, with a phone that does not
# answer. Needs a Mac, but no simulator. Takes under a minute.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$PWD/out/answers"
mkdir -p "$out"
xcrun swiftc -o "$out/test" tool/answers_on_mac/main.swift \
  packages/engine/ios/engine/Sources/engine/Answer.swift
"$out/test"
