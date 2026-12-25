#!/usr/bin/env python3
"""Copies about 150 images of the drawn test gallery, the same ones every time.

Takes some of every shelf, and copies always with all of their group.
Usage: small_gallery.py <testdata folder> <new folder>
"""
import collections
import csv
import pathlib
import shutil
import sys

WANTED = 150


def main():
    testdata, new = map(pathlib.Path, sys.argv[1:])
    with open(testdata / "labels.csv", encoding="utf-8") as file:
        rows = list(csv.DictReader(file))
    # Images that belong together move together.
    groups = collections.defaultdict(list)
    for row in rows:
        groups[row["copy_group"] or row["path"]].append(row)
    shelves = collections.defaultdict(list)
    for group in groups.values():
        shelves[group[0]["shelf"]].append(group)

    chosen = []
    turn = 0
    while len(chosen) < WANTED:
        for shelf in sorted(shelves):
            # The walk clears the good-morning shelf, so it gets three times as many.
            share = 3 if shelf == "goodMorning" else 1
            for group in shelves[shelf][turn * share : (turn + 1) * share]:
                chosen += group
        turn += 1

    shutil.rmtree(new, ignore_errors=True)
    for row in chosen:
        target = new / row["path"]
        target.parent.mkdir(parents=True, exist_ok=True)
        # With its date, which the festivals need.
        shutil.copy2(testdata / "gallery" / row["path"], target)
    count = collections.Counter(row["shelf"] for row in chosen)
    print(len(chosen), "images:", dict(sorted(count.items())))


if __name__ == "__main__":
    main()
