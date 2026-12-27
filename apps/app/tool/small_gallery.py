#!/usr/bin/env python3
"""Copies about 200 images of the drawn test gallery, the same ones every time.

Takes some of every shelf, and copies always with all of their group. Then enough of
one year for "Your 2026 in forwards", screenshots, and photos from the camera, two of
them taken in this week a year ago, for "You kept this one".
Usage: small_gallery.py <testdata folder> <new folder> [forwards | photos]
With "forwards" only the first 150. With "photos" only the photos from the camera, for
a phone without any forward.
"""
import collections
import csv
import datetime
import os
import pathlib
import shutil
import sys

WANTED = 150
# The app tells about a year from 50 forwards on. The phone puts some elsewhere.
OF_THE_YEAR = 100
YEAR = "2026"
# Not festivals: on a phone that got all its images today, those may be on Take a look.
YEAR_KINDS = ("goodMorning", "birthdays")
SCREENSHOTS = 14
PHOTOS = 12
A_YEAR_AGO = 2


def last_year(photo, days):
    """Makes it look as if the camera took it a year ago, `days` before today."""
    today = datetime.datetime.now().replace(hour=11, minute=20 + days, second=5)
    taken = today - datetime.timedelta(days=364 + days)
    new = photo.with_name(f"IMG_{taken:%Y%m%d_%H%M%S}.jpg")
    old = datetime.datetime.strptime(photo.stem, "IMG_%Y%m%d_%H%M%S")
    # The camera's own note has the same length for every date.
    new_bytes = photo.read_bytes().replace(
        f"{old:%Y:%m:%d %H:%M:%S}".encode(), f"{taken:%Y:%m:%d %H:%M:%S}".encode()
    )
    photo.unlink()
    new.write_bytes(new_bytes)
    os.utime(new, (taken.timestamp(), taken.timestamp()))


def main():
    testdata, new = map(pathlib.Path, sys.argv[1:3])
    only = sys.argv[3] if len(sys.argv) > 3 else None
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
    while len(chosen) < WANTED and only != "photos":
        for shelf in sorted(shelves):
            # The walk clears the good-morning shelf, so it gets three times as many.
            share = 3 if shelf == "goodMorning" else 1
            for group in shelves[shelf][turn * share : (turn + 1) * share]:
                chosen += group
        turn += 1

    taken = {row["path"] for row in chosen}
    rest = [row for row in rows if row["path"] not in taken and not row["copy_group"]]
    photos = [r for r in rest if r["source"] == "camera" and r["kind"] == "photo"][:PHOTOS]
    if only == "forwards":
        photos = []
    chosen += photos
    if only is None:

        def counts(row):
            return (
                row["shelf"] in YEAR_KINDS
                and row["date"].startswith(YEAR)
                and not row["copy_group"]
            )

        chosen += [r for r in rest if r["kind"] == "screenshot"][:SCREENSHOTS]
        missing = OF_THE_YEAR - sum(counts(r) for r in chosen)
        chosen += [r for r in rest if counts(r)][: max(0, missing)]

    shutil.rmtree(new, ignore_errors=True)
    for row in chosen:
        target = new / row["path"]
        target.parent.mkdir(parents=True, exist_ok=True)
        # With its date, which the festivals need.
        shutil.copy2(testdata / "gallery" / row["path"], target)
    for days, row in enumerate(photos[-A_YEAR_AGO:]):
        last_year(new / row["path"], days)
    count = collections.Counter(row["shelf"] for row in chosen)
    print(len(chosen), "images:", dict(sorted(count.items())))


if __name__ == "__main__":
    main()
