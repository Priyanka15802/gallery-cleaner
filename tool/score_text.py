#!/usr/bin/env python3
"""What share of the words drawn on the test gallery did Android read?

Usage: score_text.py <read.jsonl>
Each line is {"path": ..., "text": ...}, as engine_lab writes it. Fails when a
language falls below the share it had on 25 December 2026, less about 2 in 100.
"""
import collections
import csv
import json
import pathlib
import re
import sys
import unicodedata

LABELS = pathlib.Path(__file__).parent.parent / "testdata" / "labels.csv"
AT_LEAST = {"en": 94, "hi": 94, "hi-Latn": 86}


def words(text):
    text = unicodedata.normalize("NFC", text).casefold()
    # Letters, their vowel signs, and digits. Everything else separates words.
    return re.findall(r"[a-z0-9\u0900-\u0963\u0966-\u097f]{2,}", text)


def main():
    with LABELS.open(encoding="utf-8", newline="") as file:
        labels = {row["path"]: row for row in csv.DictReader(file)}
    found, drawn = collections.Counter(), collections.Counter()
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        row = json.loads(line)
        label = labels.pop(row["path"].split("/gallery/")[-1])
        have = collections.Counter(words(row["text"] or ""))
        want = collections.Counter(words(label["text"]))
        found[label["language"]] += (have & want).total()
        drawn[label["language"]] += want.total()
    if labels:
        sys.exit(f"{len(labels)} images were not read, such as {next(iter(labels))}.")
    share = {key: 100 * found[key] / drawn[key] for key in AT_LEAST}
    for key, value in share.items():
        print(f"{key}: {value:.1f} of every 100 words were read")
    if any(share[key] < AT_LEAST[key] for key in AT_LEAST):
        sys.exit(f"Fewer words were read than before ({AT_LEAST}).")


if __name__ == "__main__":
    main()
