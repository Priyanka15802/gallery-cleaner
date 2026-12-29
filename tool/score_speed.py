#!/usr/bin/env python3
"""Which drawn images did a search on an emulator tick, and which wrongly?

Usage: score_speed.py <ticks.txt>
       score_speed.py --compare <facts of the earlier version> <facts of this one>
Each line is folder and name, shelf, and 1 when ticked, as the app's database
has them. Further copies of the gallery are counted like the first one,
and photos of people only for whether they are ticked. The facts are one image in JSON on
each line, and the comparison names every image that did not come out the same.
"""
import collections
import csv
import json
import pathlib
import re
import sys

LABELS = pathlib.Path(__file__).parent.parent / "testdata" / "labels.csv"


def main():
    with LABELS.open(encoding="utf-8", newline="") as file:
        labels = {row["path"]: row for row in csv.DictReader(file)}
    ticked, wrong, guarded, safe = 0, [], 0, 0
    rows, staying = [], set()
    people = people_ticked = 0
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        path, shelf, tick = line.rsplit("|", 2)
        if "/people/" in path:
            people += 1
            people_ticked += tick == "1"
            continue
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
    if people:
        print(f"Real photos, most of them of people: {people}, {people_ticked} ticked")


def compare(earlier, later):
    before, now = facts(earlier), facts(later)
    # What a person sees first, then what led to it.
    for name in ("shelf", "ticked", "guards", "reasons", "words", "safety"):
        changed = [path for path in before if path not in now or before[path][name] != now[path][name]]
        print(f"{name}: {len(changed)} of {len(before)} images came out differently")
        for path in changed[:40]:
            was, is_ = before[path][name], now.get(path, collections.defaultdict(str))[name]
            print(f"  {path}: {str(was)[:200]!r}, now {str(is_)[:200]!r}")


def facts(file):
    rows = map(json.loads, pathlib.Path(file).read_text("utf-8").splitlines())
    return {row["path"]: row for row in rows}


if __name__ == "__main__":
    if sys.argv[1] == "--compare":
        compare(*sys.argv[2:])
    else:
        main()
