#!/usr/bin/env python3
"""C53: writes the numbers of the New Year wave from what the readers read and the rules decided.

Usage: score_new_year.py <decided.jsonl> <out.md> [run description]
decided.jsonl comes from packages/engine/test/rules/cards_test.dart with
CARDS_CSV=testdata/cards/new_year.csv. For each style it says how many cards stand
ticked on a shelf, how many wait on their shelf without a tick, how many wait in
Take a look, and how many are nowhere. For each kind of trap it says where they
went, and it names every trap that is ticked in advance. None may be.
"""
import collections
import csv
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
PHONES = (("truth", "The true words, as if read perfectly"), ("android", "Android emulator"),
          ("iphone", "iPhone simulator"))
STYLE_ORDER = ("big_year", "zero_shape", "balloons", "chocolate", "sand", "fire", "fireworks_script",
               "sunrise_photo", "goodbye_welcome", "two_scripts", "verse", "shop_wish", "society_wish",
               "morning_new_year", "old_year")
LANG_ORDER = ("en", "hi", "hi-Latn", "mr", "gu", "bn", "ta", "te")


def main():
    decided = {}
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        if line.strip():
            row = json.loads(line)
            decided[row["id"]] = row
    with open(HERE / "new_year.csv", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    run = sys.argv[3] if len(sys.argv) > 3 else ""
    where_all = [(k, n) for k, n in PHONES if any(k in decided[r["id"]] for r in rows)]
    cards = [r for r in rows if r["group"] == "card"]
    traps = [r for r in rows if r["group"] != "card"]
    out = []
    say = out.append

    def got(r, where):
        return decided[r["id"]].get(where, {})

    def place(r, where):
        g = got(r, where)
        if g.get("ticked"):
            return "ticked"
        shelf = g.get("shelf", "none")
        if shelf in ("festivals", "goodMorning"):
            return "shelf"
        if shelf == "notSure":
            return "look"
        if shelf == "none":
            return "nowhere"
        return "elsewhere"

    def card_table(title, key, order):
        groups = collections.defaultdict(list)
        for r in cards:
            groups[key(r)].append(r)
        keys = [k for k in order if k in groups] + sorted(k for k in groups if k not in order)
        for where, name in where_all:
            say(f"\n### {title}: {name}\n")
            say(f"| {title} | Cards | Ticked on a shelf | On its shelf, no tick | Take a look | Elsewhere | Nowhere |\n"
                "| --- | --- | --- | --- | --- | --- | --- |")
            for k in keys + ["**all**"]:
                g = cards if k == "**all**" else groups[k]
                c = collections.Counter(place(r, where) for r in g)
                say(f"| {k} | {len(g)} | {c['ticked']} | {c['shelf']} | {c['look']} | {c['elsewhere']} | {c['nowhere']} |")

    say("# C53: the New Year wave, drawn\n")
    say("Written by `testdata/cards/score_new_year.py`" + (f" from {run}" if run else "") + ". The 200 cards and "
        "108 traps are drawn by `testdata/cards/new_year.py`; `testdata/cards/new_year.csv` says what a careful "
        "person would decide for each. The rules decide on the words, with the picture counted as a smooth drawn "
        "card with nobody on it, except the traps taken with the camera.\n")
    say("## In short\n")
    for where, name in where_all:
        c = collections.Counter(place(r, where) for r in cards)
        wrong = [r for r in traps if got(r, where).get("ticked")]
        say(f"- **{name}:** {c['ticked']} of {len(cards)} cards ticked, {c['shelf']} more on their shelf, "
            f"{c['look']} in Take a look, {c['nowhere']} nowhere. **Traps ticked in advance: {len(wrong)} of {len(traps)}.**")
    card_table("Style", lambda r: r["style"], STYLE_ORDER)
    card_table("Language", lambda r: r["language"].split("+")[0], LANG_ORDER)

    say("\n## The traps\n")
    kinds = list(dict.fromkeys(r["kind"] for r in sorted(traps, key=lambda r: r["kind"])))
    for where, name in where_all:
        say(f"\n### {name}\n")
        say("| Trap | Count | Where a careful person puts it | Ticked | Where they went |\n| --- | --- | --- | --- | --- |")
        for k in kinds:
            g = [r for r in traps if r["kind"] == k]
            went = collections.Counter(got(r, where).get("shelf", "none") for r in g)
            ticked = sum(bool(got(r, where).get("ticked")) for r in g)
            say(f"| {k} | {len(g)} | {g[0]['answer']} | {ticked} | "
                + ", ".join(f"{s} {n}" for s, n in went.most_common()) + " |")
        for r in traps:
            if got(r, where).get("ticked"):
                read = (got(r, where).get("text") or "").replace("\n", " / ")
                say(f"- **Ticked:** {r['id']} {r['kind']}: \"{r['text_on_image'][:100]}\""
                    + (f" read as \"{read[:100]}\"" if read else "") + f", on {got(r, where).get('shelf')}")

    say("\n## Cards not ticked on the true words\n")
    lost = [r for r in cards if not got(r, "truth").get("ticked")]
    say(f"{len(lost)} of {len(cards)}. These are lost in the deciding, whatever the phone reads.\n")
    for r in lost:
        say(f"- {r['id']} {r['style']}, {r['language']}: \"{r['text_on_image'][:90]}\" -> {got(r, 'truth').get('shelf')}")
    for where, name in where_all[1:]:
        only = [r for r in cards if got(r, "truth").get("ticked") and not got(r, where).get("ticked")]
        say(f"\n## Cards that only the reading lost: {name}\n")
        say(f"{len(only)}.\n")
        for r in only[:40]:
            read = (got(r, where).get("text") or "").replace("\n", " / ")
            say(f"- {r['id']} {r['style']}, {r['language']}: \"{r['text_on_image'][:70]}\" read as \"{read[:70]}\"")
    pathlib.Path(sys.argv[2]).write_text("\n".join(out) + "\n", "utf-8")


if __name__ == "__main__":
    main()
