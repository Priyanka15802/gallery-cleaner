#!/usr/bin/env python3
"""C43: counts what a second reading in each cheap way would win.

Usage: score_trial.py <out/trial> <cards_trial.md> [run description]
<out/trial>/decided.jsonl comes from packages/engine/test/rules/cards_trial_test.dart;
the iPhone's read.txt of each way, which says how long a reading took, lies in
<out/trial>/iphone/<way>/. A card is found when it is ticked in advance.
"""
import collections
import csv
import json
import pathlib
import re
import statistics
import sys

HERE = pathlib.Path(__file__).resolve().parent
PHONES = (("android", "Android emulator"), ("iphone", "iPhone simulator"))
WAYS = {
    "large": "twice as large",
    "grey": "grey, contrast stretched",
    "brightest": "only the brightest colour at each spot",
    "inverted": "light turned to dark",
    "local_bw": "black and white by the light around each spot",
    "latin": "Android's reader for Latin letters",
}
# The ways the engine reads again in (lib/src/scan/second_readers.dart).
CHOSEN = {"android": "brightest+inverted", "iphone": "brightest+inverted"}
STYLE_ORDER = ("plain_bold", "ornate_script", "gold_glitter", "curved", "on_flowers", "two_scripts", "page_mark",
               "reforwarded", "outline_glow", "tilted", "small_text", "low_contrast")


def label(ways):
    return " + ".join(WAYS.get(w, w) for w in ways.split("+"))


def shown(ids):
    if not ids:
        return ""
    return "(" + ", ".join(ids[:6]) + (f" and {len(ids) - 6} more" if len(ids) > 6 else "") + ")"


def iphone_ms(folder, way):
    said = folder / "iphone" / way / "read.txt"
    if not said.exists():
        return None
    found = re.findall(r"read all, \d+ failed, (\d+) ms each", said.read_text("utf-8"))
    return int(found[-1]) if found else None


def main():
    folder, target = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    run = sys.argv[3] if len(sys.argv) > 3 else ""
    with open(HERE / "cards.csv", encoding="utf-8", newline="") as f:
        rows = {row["id"]: row for row in csv.DictReader(f)}
    decided = collections.defaultdict(dict)
    for line in (folder / "decided.jsonl").read_text("utf-8").splitlines():
        if line.strip():
            answer = json.loads(line)
            decided[answer["phone"]][answer["id"]] = answer

    out = [
        "# C43: a second reading, tried in six cheap ways",
        "",
        "Written by `testdata/cards/score_trial.py` from a run of `.github/workflows/cards_trial.yml`. " + run,
        "",
        "The 1,000 drawn cards and 500 images that must not be picked of C37 (`testdata/cards`) were read again "
        "by both phones, each time prepared in one way (`testdata/cards/prepare_ways.py`). Nothing in the app was "
        "changed for this. *First* is today's reading alone. *With a second reading* means: the image is ticked "
        "when the first or the second reading is ticked by the same rules, and nothing in either reading, nor in "
        "their words together, holds the tick (a paper, a word of faith, a name, a message, a face, the person's "
        "choice, a joke, everyday paper words). *On all words together* is stricter: all the words of both "
        "readings must be ticked together, with the writing that either could not read. *Asked for* counts the images a second reading would be asked for: "
        "from a chat, writing seen, and neither ticked nor held after the first. *Read time* is the time of one "
        "reading on the emulator or simulator, which is slower than a phone; the second reading costs it only "
        "for the images asked for.",
        "",
    ]
    summary = {}
    for phone, title in PHONES:
        answers = decided.get(phone)
        if not answers:
            continue
        ids = [i for i in rows if i in answers]
        may = [i for i in ids if rows[i]["may_tick"] == "yes"]
        must_not = [i for i in ids if rows[i]["may_tick"] != "yes"]
        first_found = sum(answers[i]["first"] for i in may)
        first_wrong = sorted(i for i in must_not if answers[i]["first"])
        asked = [i for i in ids if answers[i]["eligible"]]
        ms = collections.defaultdict(list)
        for i in ids:
            for way, value in answers[i]["ms"].items():
                if value is not None:
                    ms[way].append(value)
        if phone == "iphone":
            times = {w: iphone_ms(folder, w) for w in ["as_is", *WAYS]}
        else:
            times = {w: round(statistics.mean(v)) for w, v in ms.items() if v}
        sets = sorted(answers[ids[0]]["second"])
        table = []
        def engine(i, s, key="second"):
            # As the engine does it: a first tick stays, and the second reading is asked
            # for only where the first could not decide.
            return answers[i]["first"] or (answers[i]["eligible"] and bool(answers[i].get(key, {}).get(s)))

        for s in sets:
            ticked = [i for i in ids if engine(i, s)]
            found = sum(rows[i]["may_tick"] == "yes" for i in ticked)
            wrong = sorted(i for i in ticked if rows[i]["may_tick"] != "yes")
            new = [i for i in ticked if not answers[i]["first"]]
            lost = [i for i in may if answers[i]["first"] and not engine(i, s)]
            alone = None if "+" in s else sum(answers[i]["alone"].get(s, False) for i in may)
            cost = sum(times.get(w) or 0 for w in s.split("+"))
            merged = sum(engine(i, s, "merged") for i in may)
            merged_wrong = sum(engine(i, s, "merged") for i in must_not)
            table.append({
                "set": s, "found": found, "gain": found - first_found, "wrong": wrong, "lost": lost,
                "new_asked": sum(i in asked for i in new), "alone": alone, "cost": cost,
                "merged": merged, "merged_wrong": merged_wrong,
            })
        table.sort(key=lambda r: (-r["gain"], len(r["wrong"]), r["cost"]))
        summary[phone] = (first_found, len(may), table)
        base = times.get("as_is")
        out += [
            f"## {title}",
            "",
            f"**First reading:** {first_found} of {len(may)} forwards ticked, {len(first_wrong)} wrongly"
            f"{' ' + shown(first_wrong) if first_wrong else ''}. Read time {base or '?'} ms. A second reading would be asked "
            f"for {len(asked)} of {len(ids)} images.",
            "",
            "| Second reading | Found | More than first | Wrong ticks | Ticks taken back | Alone it finds | On all words together | Read time, ms |",
            "| --- | --- | --- | --- | --- | --- | --- | --- |",
        ]
        for r in table:
            out.append(
                f"| {label(r['set'])} | {r['found']} | {r['gain']:+d} | {len(r['wrong'])} "
                f"{shown(r['wrong'])}".rstrip() + f" | {len(r['lost'])} | "
                f"{'' if r['alone'] is None else r['alone']} | {r['merged']} ({r['merged_wrong']} wrong) | {r['cost'] or '?'} |")
        out.append("")
        # Where the ways the engine uses win, by style.
        chosen = CHOSEN.get(phone)
        if chosen and chosen in sets:
            best = chosen
            by = collections.Counter()
            of = collections.Counter()
            for i in may:
                style = rows[i]["style"]
                of[style] += 1
                if engine(i, best) and not answers[i]["first"]:
                    by[style] += 1
            first_by = collections.Counter(rows[i]["style"] for i in may if answers[i]["first"])
            out += [
                f"Where the engine's second reading, {label(best)}, wins, by style:",
                "",
                "| Style | First | With it |",
                "| --- | --- | --- |",
            ]
            for style in STYLE_ORDER:
                if of[style]:
                    out.append(f"| {style} | {first_by[style]} of {of[style]} | {first_by[style] + by[style]} |")
            out.append("")
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(out) + "\n", "utf-8")
    print("\n".join(out))


if __name__ == "__main__":
    main()
