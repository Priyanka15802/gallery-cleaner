#!/usr/bin/env bash
# Reads the test gallery with Apple's Vision and our Hindi reader, on a Mac.
# Needs testdata/gallery. Writes out/hindi/readings.jsonl.
set -euo pipefail
cd "$(dirname "$0")/.."
engine=packages/engine/ios/engine/Sources/engine
out="$PWD/out/hindi"
mkdir -p "$out"
for model in TextFinder DevanagariLines; do
  xcrun coremlcompiler compile "$engine/$model.mlpackage" "$out"
done
xcrun swiftc -O -g -o "$out/read" tool/hindi_on_mac/main.swift \
  "$engine/HindiReader.swift" "$engine/TextFinder.swift" "$engine/LocalModel.swift"
python3 - >"$out/paths.txt" <<'PY'
import csv
# Everything in Hindi and a third of the rest, because Apple's part is slow here.
with open("testdata/labels.csv", encoding="utf-8", newline="") as file:
    labels = [x for x in csv.DictReader(file) if x["text"] and x["copy_kind"] in ("", "original")]
hindi = [x["path"] for x in labels if x["language"] == "hi"]
print(*hindi, *[x["path"] for x in labels if x["language"] != "hi"][::3], sep="\n")
PY
sysctl -n machdep.cpu.brand_string
head -1 "$out/paths.txt" >"$out/one.txt"
lldb --batch -o "process launch -i $out/one.txt -- testdata/gallery $out/one.jsonl cpu" -k "bt 25" -k quit "$out/read" 2>&1 | cut -c1-300 || true
for units in all gpu cpu; do
  echo "== the first 10 images, on: $units"
  head -2 "$out/paths.txt" | "$out/read" testdata/gallery "$out/$units.jsonl" "$units" 2>&1 | cut -c1-900 || true
  cat "$out/$units.jsonl"
  head -10 "$out/paths.txt" | "$out/read" testdata/gallery "$out/$units.jsonl" "$units" || true
done
echo "== all of them"
awk 'NR % 2' "$out/paths.txt" | "$out/read" testdata/gallery "$out/odd.jsonl" all &
awk 'NR % 2 == 0' "$out/paths.txt" | "$out/read" testdata/gallery "$out/even.jsonl" all
wait $!
cat "$out/odd.jsonl" "$out/even.jsonl" >"$out/readings.jsonl"
