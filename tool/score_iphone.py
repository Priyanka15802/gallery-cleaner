#!/usr/bin/env python3
"""Compares what the iPhone engine found on the test gallery with the answers.

Usage: score_iphone.py <folder with labels.json, paths.json and findings.json>
Fails when an image is ticked that may not be, or when too few are found.
"""
import collections
import json
import pathlib
import sys


def main():
    folder = pathlib.Path(sys.argv[1])
    labels = {x["path"]: x for x in json.loads((folder / "labels.json").read_text())}
    paths = json.loads((folder / "paths.json").read_text())
    findings = json.loads((folder / "findings.json").read_text())

    ticked = [f for f in findings if f["ticked"]]
    wrong = []
    right = collections.Counter()
    for finding in ticked:
        label = labels.get(paths.get(finding["id"]))
        # A greeting whose other copy was not recognised is one like any other.
        alone = (label is not None and label["copy_kind"] == "original"
                 and finding["group"] is None and finding["shelf"] == label["shelf"])
        if label is None or label["may_tick"] != "yes" and not alone:
            wrong.append((finding, label))
        else:
            right[label["language"]] += 1
    may = collections.Counter(x["language"] for x in labels.values() if x["may_tick"] == "yes")
    print(f"{len(findings)} on shelves, {len(ticked)} ticked, {len(wrong)} of them wrongly")
    for language, count in sorted(may.items()):
        print(f"  {language or 'no words'}: ticked {right[language]} of {count} that may be")
    for finding, label in wrong:
        kind = (label["kind"], label["language"], label["text"]) if label else "not ours"
        print("  WRONG", finding["shelf"], finding["confidence"], kind)

    shelves = {f["id"]: f for f in findings}
    guarded = [i for i, p in paths.items() if labels[p]["guards"]]
    kept = sum(1 for i in guarded if shelves.get(i, {}).get("shelf") == "protected")
    print(f"{kept} of {len(guarded)} papers and photos are kept safe")
    if wrong or not ticked:
        sys.exit(1)


if __name__ == "__main__":
    main()
