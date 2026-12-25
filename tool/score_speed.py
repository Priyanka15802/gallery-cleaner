#!/usr/bin/env python3
"""Which drawn images did a search on an emulator tick, and which wrongly?

Usage: score_speed.py <ticks.txt>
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
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        path, shelf, tick = line.rsplit("|", 2)
        label = labels.get(path) or labels[re.sub(r"-\d+(\.\w+)$", r"\1", path)]
        ticked += tick == "1"
        # The one that stays, when its changed copy was not recognised. It is then a
        # greeting like any other.
        is_alone = label["copy_kind"] == "original" and shelf == label["shelf"]
        if tick == "1" and label["may_tick"] != "yes" and not is_alone:
            wrong.append(f"{path} ({label['kind']}, {label['copy_kind'] or 'no copy'}, {shelf})")
        if label["guards"]:
            guarded += 1
            safe += shelf == "protected"
    print(f"{ticked} ticked, {len(wrong)} of them not allowed. {safe} of {guarded} guarded ones on Kept safe")
    for one in wrong:
        print(f"  not allowed: {one}")


if __name__ == "__main__":
    main()
