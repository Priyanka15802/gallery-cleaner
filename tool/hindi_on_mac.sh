#!/usr/bin/env bash
# Reads the test gallery with Apple's Vision and our Hindi reader, on a Mac.
# Needs testdata/gallery. Writes out/hindi/readings.jsonl.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=packages/engine/ios/engine/Sources/engine
out="$PWD/out/hindi"
mkdir -p "$out"
xcrun coremlcompiler compile "$engine/DevanagariLines.mlpackage" "$out"
xcrun swiftc -O -o "$out/read" tool/hindi_on_mac/main.swift "$engine/HindiReader.swift"
python3 - >"$out/paths.txt" <<'PY'
import csv
with open("testdata/labels.csv", encoding="utf-8", newline="") as file:
    for label in csv.DictReader(file):
        if label["text"] and label["copy_kind"] in ("", "original"):
            print(label["path"])
PY
split -n r/2 "$out/paths.txt" "$out/part." 2>/dev/null ||
  awk -v out="$out/part." '{ print > (out (NR % 2 ? "aa" : "ab")) }' "$out/paths.txt"
"$out/read" testdata/gallery <"$out/part.aa" >"$out/aa.jsonl" &
"$out/read" testdata/gallery <"$out/part.ab" >"$out/ab.jsonl"
wait $!
cat "$out/aa.jsonl" "$out/ab.jsonl" >"$out/readings.jsonl"
