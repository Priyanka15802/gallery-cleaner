#!/usr/bin/env bash
# Reads the test gallery with Apple's Vision and our Hindi reader, on a Mac.
# Needs testdata/gallery. Writes out/hindi/readings.jsonl.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=packages/engine/ios/engine/Sources/engine
out="$PWD/out/hindi"
mkdir -p "$out"
xcrun coremlcompiler compile "$engine/DevanagariLines.mlpackage" "$out"
xcrun swiftc -Onone -g -o "$out/read" tool/hindi_on_mac/main.swift "$engine/HindiReader.swift"
python3 - >"$out/paths.txt" <<'PY'
import csv
# Everything in Hindi and a third of the rest, because Apple's part is slow here.
with open("testdata/labels.csv", encoding="utf-8", newline="") as file:
    labels = [x for x in csv.DictReader(file) if x["text"] and x["copy_kind"] in ("", "original")]
hindi = [x["path"] for x in labels if x["language"] == "hi"]
print(*hindi, *[x["path"] for x in labels if x["language"] != "hi"][::3], sep="\n")
PY
for units in cpu all; do
  echo "== the first 10 images, on: $units"
  head -2 "$out/paths.txt" | HINDI_DEBUG=1 "$out/read" testdata/gallery "$out/$units.jsonl" "$units" 2>&1 | cut -c1-600 || true
  cat "$out/$units.jsonl"
  head -10 "$out/paths.txt" | "$out/read" testdata/gallery "$out/$units.jsonl" "$units"
done
python3 -c 'import json, sys; [json.loads(x) for x in open(sys.argv[1])]' "$out/cpu.jsonl"
echo "== all of them"
awk 'NR % 2' "$out/paths.txt" | "$out/read" testdata/gallery "$out/odd.jsonl" cpu &
awk 'NR % 2 == 0' "$out/paths.txt" | "$out/read" testdata/gallery "$out/even.jsonl" cpu
wait $!
cat "$out/odd.jsonl" "$out/even.jsonl" >"$out/readings.jsonl"
