#!/usr/bin/env bash
# Reads the test gallery with Apple's Vision and our own Hindi reader. Needs a
# Mac and testdata/gallery, but no simulator.
# Usage: hindi_on_mac.sh [how many images]
# Without a number it reads all Hindi images and a third of the others, and
# writes out/hindi/readings.jsonl. `pack_readings.py` turns that into test data.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=packages/engine/ios/engine/Sources/engine
out="$PWD/out/hindi"
mkdir -p "$out"
for model in TextFinder DevanagariLines; do
  xcrun coremlcompiler compile "$engine/$model.mlpackage" "$out"
done
xcrun swiftc -O -o "$out/read" tool/hindi_on_mac/main.swift \
  "$engine/HindiReader.swift" "$engine/TextFinder.swift" "$engine/LocalModel.swift"
python3 - "${1:-10000}" >"$out/paths.txt" <<'PY'
import csv, sys
with open("testdata/labels.csv", encoding="utf-8", newline="") as file:
    labels = [x for x in csv.DictReader(file) if x["text"] and x["copy_kind"] in ("", "original")]
hindi = [x["path"] for x in labels if x["language"] == "hi"]
others = [x["path"] for x in labels if x["language"] != "hi"][::3]
print("\n".join((hindi + others)[:int(sys.argv[1])]))
PY
# On the plain processor first, because Core ML has crashed only there.
head -10 "$out/paths.txt" | "$out/read" testdata/gallery "$out/cpu.jsonl" cpu
"$out/read" testdata/gallery "$out/readings.jsonl" all <"$out/paths.txt"
python3 tool/pack_readings.py "$out/readings.jsonl"
