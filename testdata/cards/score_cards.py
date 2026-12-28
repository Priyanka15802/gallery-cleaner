#!/usr/bin/env python3
"""Writes docs/input/cards_result.md from what the readers read and the rules decided.

Usage: score_cards.py <decided.jsonl> <cards_result.md> [run description]
decided.jsonl comes from packages/engine/test/rules/cards_test.dart. A card is
found when it is ticked in advance. A lost card is lost in the deciding when
the rules miss it even on its true words, and lost in the reading when the
rules tick it on its true words but not on what the phone read.
"""
import collections
import csv
import json
import pathlib
import re
import sys
import unicodedata

HERE = pathlib.Path(__file__).resolve().parent
PHONES = (("android", "Android emulator"), ("iphone", "iPhone simulator"))
STYLE_ORDER = ("plain_bold", "ornate_script", "gold_glitter", "curved", "on_flowers", "two_scripts", "page_mark",
               "reforwarded", "outline_glow", "tilted", "small_text", "low_contrast")
LANG_ORDER = ("en", "hi", "hi-Latn", "mr", "gu", "bn", "ta", "te", "pa")


def words(text):
    text = unicodedata.normalize("NFC", text or "").casefold()
    return re.findall(r"[0-9a-z\u0900-\u0963\u0966-\u0dff\u200c\u200d]{2,}", text)


def share(read, true):
    want = collections.Counter(words(true))
    have = collections.Counter(words(read))
    return (have & want).total(), want.total()


def main():
    decided = {}
    for line in pathlib.Path(sys.argv[1]).read_text("utf-8").splitlines():
        if line.strip():
            row = json.loads(line)
            decided[row["id"]] = row
    with open(HERE / "cards.csv", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    run = sys.argv[3] if len(sys.argv) > 3 else ""
    phones = [(k, name) for k, name in PHONES if any(k in decided[r["id"]] for r in rows)]
    cards = [r for r in rows if r["may_tick"] == "yes"]
    out = []
    say = out.append

    def ticked(row, where):
        return decided[row["id"]].get(where, {}).get("ticked", False)

    def shelf(row, where):
        return decided[row["id"]].get(where, {}).get("shelf")

    def line_for(group, where):
        n = len(group)
        found = sum(ticked(r, where) for r in group)
        half = sum(not ticked(r, where) and shelf(r, where) == r["answer"] for r in group)
        if where == "truth":
            return f"{found} of {n} | {half}"
        deciding = sum(not ticked(r, where) and not ticked(r, "truth") for r in group)
        reading = sum(not ticked(r, where) and ticked(r, "truth") for r in group)
        got, want = 0, 0
        for r in group:
            g, w = share(decided[r["id"]][where].get("text"), r["text_on_image"])
            got, want = got + g, want + w
        words_read = f"{100 * got / want:.0f}" if want else "-"
        return f"{found} of {n} | {half} | {reading} | {deciding} | {words_read}"

    def table(title, key, order):
        groups = collections.defaultdict(list)
        for r in cards:
            groups[key(r)].append(r)
        keys = [k for k in order if k in groups] + sorted(k for k in groups if k not in order)
        for where, name in [("truth", "The true words, as if read perfectly")] + phones:
            say(f"\n### {title}: {name}\n")
            if where == "truth":
                say(f"| {title} | Found (ticked) | On its shelf, no tick |\n| --- | --- | --- |")
            else:
                say(f"| {title} | Found (ticked) | On its shelf, no tick | Lost in the reading | Lost in the deciding"
                    " | Words read, of 100 |\n| --- | --- | --- | --- | --- | --- |")
            for k in keys:
                say(f"| {k} | {line_for(groups[k], where)} |")
            say(f"| **all** | {line_for(cards, where)} |")

    say("# C37: a thousand cards as pictures, through the real readers\n")
    say("Written by `testdata/cards/score_cards.py` from a run of `.github/workflows/cards.yml`. "
        + (f"{run}. " if run else "")
        + "The 1,000 cards and 500 images that must not be picked are drawn by `testdata/cards/draw_cards.py`; "
          "`testdata/cards/cards.csv` says what a careful person would decide for each.\n")
    say("**How to read it.** A card is *found* when it is ticked in advance. *On its shelf, no tick* is half a "
        "success: the person sees it on the right shelf and ticks it themselves. A card that is not ticked is "
        "*lost in the deciding* when the rules leave it unticked even on its true words, and *lost in the "
        "reading* when the rules tick it on its true words but not on what the phone read. *Words read* is how "
        "many of the words drawn on the cards came back from the reader.\n")
    say("The rules decide here on the words alone, as in the exams. The picture counts as a smooth drawn card "
        "with nobody on it, which these all are. On the phones the engine also looks at the pixels and for "
        "faces, so a phone can do a little better or worse than this.\n")

    may = len(cards)
    say("## In short\n")
    for where, name in [("truth", "True words")] + phones:
        found = sum(ticked(r, where) for r in cards)
        wrong = [r for r in rows if r["may_tick"] != "yes" and ticked(r, where)]
        say(f"- **{name}:** {found} of {may} forwards ticked, {len(wrong)} wrong ticks.")
    table("Style", lambda r: r["style"], STYLE_ORDER)
    table("Language", lambda r: r["language"].split("+")[0], LANG_ORDER)
    table("Kind", lambda r: r["kind"], ("morning", "night", "festival", "birthday", "quote"))

    say("\n## Ticked although it must not be\n")
    must_not = [r for r in rows if r["may_tick"] != "yes"]
    for where, name in [("truth", "True words")] + phones:
        wrong = [r for r in must_not if ticked(r, where)]
        say(f"\n**{name}:** {len(wrong)} of {len(must_not)}.\n")
        for r in wrong:
            read = decided[r["id"]][where].get("text")
            seen = f' read as "{read.replace(chr(10), " / ")[:120]}"' if read is not None else ""
            say(f"- {r['id']} {r['kind']} ({r['style']}, {r['language']}): \"{r['text_on_image'][:100]}\"{seen}, "
                f"got {shelf(r, where)}")

    say("\n## Festival keys\n")
    fest = [r for r in cards if r["festival_key"]]
    for where, name in [("truth", "True words")] + phones:
        right = sum(decided[r["id"]].get(where, {}).get("key") == r["festival_key"] for r in fest)
        say(f"- **{name}:** {right} of {len(fest)} festival cards have the right key.")

    say("\n## Why the reading lost them\n")
    say("Each card that the rules tick on its true words but not on what the phone read, sorted by the first "
        "reason that explains it. *Writing it could not read:* the phone also saw writing that it could not "
        "read, and the rules then tick nothing; without that sign the read words alone would be ticked. "
        "*A line broken:* the words are ticked when the phone's lines are put together into one, so the "
        "reader broke a greeting where the card does not. *Words misread or missed:* everything else.\n")
    say("| Phone | Lost in the reading | Writing it could not read | A line broken | Words misread or missed |\n"
        "| --- | --- | --- | --- | --- |")
    for where, name in phones:
        lost = [r for r in cards if ticked(r, "truth") and not ticked(r, where)]
        flag = [r for r in lost if decided[r["id"]][where].get("unread") and decided[r["id"]][where].get("withoutUnread")]
        rest = [r for r in lost if r not in flag]
        broken = [r for r in rest if decided[r["id"]][where].get("asOneLine")]
        say(f"| {name} | {len(lost)} | {len(flag)} | {len(broken)} | {len(rest) - len(broken)} |")

    say("\n## Cards that only the reading lost\n")
    for where, name in phones:
        lost = [r for r in cards if ticked(r, "truth") and not ticked(r, where)]
        say(f"\n**{name}:** {len(lost)}. The first 25:\n")
        for r in lost[:25]:
            read = (decided[r["id"]][where].get("text") or "").replace("\n", " / ")
            say(f"- {r['id']} {r['style']}, {r['language']}: \"{r['text_on_image'][:80]}\" read as \"{read[:80]}\"")

    pathlib.Path(sys.argv[2]).write_text("\n".join(out) + "\n", "utf-8")


if __name__ == "__main__":
    main()
