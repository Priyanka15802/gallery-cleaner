#!/usr/bin/env python3
"""Which drawn images did a search on an emulator tick, and which wrongly?

Usage: score_speed.py <ticks.txt> [ticks of the earlier version]
Each line is folder and name, shelf, and 1 when ticked, as the app's database
has them. Further copies of the gallery are counted like the first one.
"""
import csv
import pathlib
import re
import sys

LABELS = pathlib.Path(__file__).parent.parent / "testdata" / "labels.csv"


def main():
    with LABELS.open(encoding="utf-8", newline="") as file:
        labels = {row["path"]: row for row in csv.DictReader(file)}
    ticked, wrong, guarded, safe = 0, [], 0, 0
    rows, staying = [], set()
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        path, shelf, tick = line.rsplit("|", 2)
        label = labels.get(path) or labels[re.sub(r"-\d+(\.\w+)$", r"\1", path)]
        rows.append((path, shelf, tick, label))
        if tick != "1" and label["copy_group"]:
            staying.add(label["copy_group"])
    for path, shelf, tick, label in rows:
        ticked += tick == "1"
        # The one that stays, when its changed copy was not recognised. It is then a
        # greeting like any other.
        is_alone = label["copy_kind"] == "original" and shelf == label["shelf"]
        # All images are equally old on an emulator, so another one of equal files
        # may be the one that stays.
        is_alone |= label["copy_kind"] == "original" and shelf == "copies" and label["copy_group"] in staying
        if tick == "1" and label["may_tick"] != "yes" and not is_alone:
            wrong.append(f"{path} ({label['kind']}, {label['copy_kind'] or 'no copy'}, {shelf})")
        if label["guards"]:
            guarded += 1
            safe += shelf == "protected"
    print(f"{ticked} ticked, {len(wrong)} of them not allowed. {safe} of {guarded} guarded ones on Kept safe")
    for one in wrong:
        print(f"  not allowed: {one}")
    if len(sys.argv) > 2 and pathlib.Path(sys.argv[2]).exists():
        before, now = ticks(sys.argv[2]), ticks(sys.argv[1])
        for path in sorted(before.keys() & now.keys()):
            if before[path][1] != now[path][1]:
                print(f"  {'newly ticked' if now[path][1] == '1' else 'no longer ticked'}: "
                      f"{path} ({before[path][0]}, now {now[path][0]})")


def ticks(file):
    lines = pathlib.Path(file).read_text("utf-8").splitlines()
    return {path: (shelf, tick) for path, shelf, tick in (line.rsplit("|", 2) for line in lines)}


if __name__ == "__main__":
    main()
