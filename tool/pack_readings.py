#!/usr/bin/env python3
"""Scores the Hindi words in what `hindi_on_mac.sh` wrote, and packs it for the tests.

Usage: pack_readings.py out/hindi/readings.jsonl [packages/engine/test/iphone/gallery_readings.jsonl.gz]
Fails when fewer than 85 of 100 words were read.
"""
import csv
import gzip
import json
import pathlib
import re
import sys
import unicodedata

LABELS = pathlib.Path(__file__).parent.parent / "testdata/labels.csv"


def words(text):
    text = unicodedata.normalize("NFD", text).replace("\u093c", "").replace("\u0901", "\u0902")
    return re.findall("[\u0900-\u0963\u0966-\u097f]+", text)


def short(line):
    return [x if isinstance(x, str) else round(float(x), 3) for x in line]


def main():
    with open(sys.argv[1], encoding="utf-8") as file:
        rows = sorted((json.loads(line) for line in file), key=lambda row: row["path"])
    with open(LABELS, encoding="utf-8", newline="") as file:
        labels = {label["path"]: label for label in csv.DictReader(file)}
    right = total = 0
    for row in rows:
        if labels[row["path"]]["language"] != "hi":
            continue
        read = {word for line in row["hindi"] for word in words(line[0])}
        wanted = words(labels[row["path"]]["text"])
        total += len(wanted)
        right += sum(word in read for word in wanted)
    print(f"{right} of {total} Hindi words were read")
    if len(sys.argv) > 2:
        packed = [json.dumps({key: row[key] if key in ("path", "size") else [short(x) for x in row[key]]
                              for key in ("path", "size", "areas", "lines", "hindi")},
                             ensure_ascii=False, separators=(",", ":")) for row in rows]
        pathlib.Path(sys.argv[2]).write_bytes(gzip.compress("\n".join(packed).encode(), mtime=0))
    if right < 0.85 * total or not total:
        sys.exit("That is too few.")


if __name__ == "__main__":
    main()
