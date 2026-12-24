#!/usr/bin/env python3
"""How many of the words drawn on the test gallery were read?

Usage: score_text.py [--at-least en=90,hi=80] <read.jsonl>...
Each line of a file is {"path": ..., "lines": [...]}, as engine_lab writes it.
"""
import argparse
import collections
import csv
import json
import pathlib
import re
import sys
import unicodedata

LABELS = pathlib.Path(__file__).parent.parent / "testdata" / "labels.csv"


def words(text):
    text = unicodedata.normalize("NFC", text).casefold()
    # Letters, their vowel signs, and digits. Everything else separates words.
    return re.findall(r"[a-z0-9\u0900-\u0963\u0966-\u097f]{2,}", text)


def score(path, labels):
    found, drawn = collections.Counter(), collections.Counter()
    for line in pathlib.Path(path).read_text("utf-8").splitlines():
        row = json.loads(line)
        label = labels[row["path"]]
        have = collections.Counter(words(" ".join(row["lines"] or [])))
        want = collections.Counter(words(label["text"]))
        found[label["language"]] += (have & want).total()
        drawn[label["language"]] += want.total()
    return {k: 100 * found[k] / drawn[k] for k in sorted(drawn) if drawn[k]}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--at-least", default="")
    parser.add_argument("files", nargs="+")
    args = parser.parse_args()
    with LABELS.open(encoding="utf-8", newline="") as file:
        labels = {row["path"]: row for row in csv.DictReader(file)}
    limits = dict(pair.split("=") for pair in args.at_least.split(",") if pair)
    good = True
    for file in args.files:
        result = score(file, labels)
        print(pathlib.Path(file).name, {k: round(v, 1) for k, v in result.items()})
        good &= all(result.get(k, 0) >= float(v) for k, v in limits.items())
    if not good:
        sys.exit(f"Fewer words were read than expected ({args.at_least}).")


if __name__ == "__main__":
    main()
