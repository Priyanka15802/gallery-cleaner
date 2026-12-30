"""B75: what may "Tick all" take on Take a look? Greetings with a second line that
the engine does not know, so that it ticks none of them in advance: on photos of
people, on photos without any, and on drawn cards. Among them the posters and
traps of C48. The lab app searches them, looks for people as carefully as the app
does afterwards, and says which images have passed.

    python tool/take_a_look.py fetch <folder>          needs Pillow
    python tool/take_a_look.py score <folder> <found>  what the lab app said

The photos are fetched as in tool/people_photos.py. Never commit or upload them.
"""

import json
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT / "tool"), str(ROOT / "testdata/people_posters")]
SECOND = "Quietude nourishes wandering albatross plumage"
CARDS = 120


def fetch(folder):
    import make_posters
    import people_photos
    from PIL import Image, ImageDraw, ImageFont

    folder = pathlib.Path(folder)
    target = folder / people_photos.CHAT
    people_photos.fetch(folder, below=SECOND, with_own=False)
    notes = {name: {**note, "set": "photo"} for name, note in json.loads((folder / "notes.json").read_text()).items()}
    # As they are, without the second line.
    make_posters.fetch(folder / "c48")
    plan = {row["id"]: row for row in make_posters.read_plan()}
    depicted = {p["photo"] for p in make_posters.read_photos() if p["group"] == "dep"}
    for name, number in json.loads((folder / "c48/notes.json").read_text()).items():
        assert name not in notes, name
        shutil.move(folder / "c48" / make_posters.CHAT / name, target / name)
        row = plan[number]
        kind = "statue" if row["photo"] in depicted else row["group"]
        notes[name] = {"id": number, "kind": kind, "set": "c48"}
    shutil.rmtree(folder / "c48")
    fonts = ROOT / "testdata/fonts"
    big, small = (ImageFont.truetype(fonts / "NotoSans-Bold.ttf", size) for size in (110, 44))
    for at in range(CARDS):
        light, dark = (at * 37 % 90 + 150, at * 53 % 90 + 150, at * 71 % 90 + 150), (30, at % 60, 90)
        card = Image.new("RGB", (1080, 1080), light)
        draw = ImageDraw.Draw(card)
        draw.rectangle((30, 30, 1050, 1050), outline=dark, width=6 + at % 9)
        for petal in range(1 + at % 6):
            x = 140 + petal * 150
            draw.ellipse((x, 760, x + 110, 870), fill=(230, 60 + 30 * petal, 60 + at % 150))
        draw.text((540, 330), people_photos.GREETINGS[(0, 1, 3)[at % 3]], font=big, fill=dark, anchor="mm")
        draw.text((540, 560), SECOND.replace("wandering ", "wandering\n"), font=small, fill=dark, anchor="mm",
                  align="center")
        name = f"IMG-20261223-WA{at:04}.jpg"
        assert name not in notes, name
        card.save(target / name, quality=80)
        notes[name] = {"id": f"card-{at}", "kind": "card", "set": "card"}
    (folder / "notes.json").write_text(json.dumps(notes))
    print(f"{len(notes)} images")


def finds_somebody(looks):
    """The limits of `SafetyReader.lookCloser`, on what the same model said again."""
    seen = re.search(r"careful (\d+) in .*somebody ([\d.]+), in a part ([\d.]+)", looks)
    # The numbers are rounded to two places.
    return int(seen[1]) > 0 or float(seen[2]) > 0.255 or float(seen[3]) > 0.405


def score(folder, found):
    notes = json.loads(pathlib.Path(folder, "notes.json").read_text())
    said = {}
    for line in pathlib.Path(found).read_text(encoding="utf-8").splitlines():
        if line.startswith("{"):
            row = json.loads(line)
            said[row["name"]] = row
    if missing := notes.keys() - said.keys():
        sys.exit(f"::error::The app said nothing about {len(missing)} images, such as {min(missing)}.")
    table, missed, wrong = {}, [], []
    for name, note in notes.items():
        row = said[name]
        kind = table.setdefault((note["set"], note["kind"]), dict.fromkeys(
            ("all", "ticked before", "offered", "passed", "person found"), 0))
        kind["all"] += 1
        kind["ticked before"] += row["ticked"]
        kind["offered"] += row["offered"]
        kind["passed"] += row["passed"]
        kind["person found"] += row["offered"] and not row["passed"]
        if row["passed"]:
            if finds_somebody(row["looks"]):
                wrong.append((note["kind"], note["id"]))
            if note["kind"] not in ("nobody", "card"):
                missed.append((note["kind"], note["id"], row["looks"]))
    lines = ["| Set | Kind | Images | Ticked by the search | In the three groups | \"Tick all\" takes | Person found |",
             "| --- | --- | --- | --- | --- | --- | --- |"]
    for (which, kind), n in sorted(table.items()):
        lines.append(f"| {which} | {kind} | " + " | ".join(str(v) for v in n.values()) + " |")
    print("\n".join(lines))
    pathlib.Path(folder, "result.md").write_text("\n".join(lines) + "\n")
    for one in missed:
        print("Taken, although somebody or a statue is on it:", *one)
    if wrong:
        sys.exit(f"::error::\"Tick all\" takes {len(wrong)} on which our look finds a person: {wrong}")
    cards = table[("card", "card")]
    if cards["passed"] < cards["all"] / 2:
        sys.exit("::error::Too few cards without people passed, so this proves nothing.")
    if sum(n["person found"] for n in table.values()) < 5:
        sys.exit("::error::The look found nobody, so this proves nothing.")
    print("\"Tick all\" takes no image on which our careful look finds a person.")


if __name__ == "__main__":
    {"fetch": fetch, "score": score}[sys.argv[1]](*sys.argv[2:])
