"""Draws the invented posters and the images that must not stand beside them, and
judges what the engine made of them on a phone.

    python tool/posters.py draw <folder>            needs testdata/requirements.txt
    python tool/posters.py photos <folder>          puts the people on 25 of them
    python tool/posters.py score <folder> <found>   what the lab app said

The words are in packages/engine/test/posters/posters.csv. 25 posters show a
person: photos of Open Images, CC BY 2.0, as in tool/people_photos.py. A Mac cannot
set Hindi, so it gets the drawn posters from another machine and puts the photos on
them itself. Never commit or upload an image with one.
"""

import csv
import io
import json
import pathlib
import random
import sys
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORDS = ROOT / "packages/engine/test/posters/posters.csv"
CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
# Ground, band, words on the ground, words on the band.
COLOURS = [
    ((255, 244, 214), (200, 40, 40), (60, 24, 16), (255, 255, 255)),
    ((24, 60, 110), (255, 190, 40), (255, 255, 255), (30, 30, 50)),
    ((232, 246, 236), (20, 110, 70), (16, 60, 40), (255, 255, 255)),
    ((255, 214, 60), (30, 30, 30), (40, 30, 0), (255, 224, 90)),
    ((250, 236, 246), (130, 30, 110), (80, 16, 70), (255, 255, 255)),
    ((20, 24, 36), (230, 80, 40), (245, 245, 245), (255, 255, 255)),
    ((226, 240, 252), (24, 90, 180), (10, 40, 90), (255, 255, 255)),
]
SIZES = [(1080, 1350), (1080, 1080), (1080, 1528), (900, 1600), (1280, 960)]


def draw(folder):
    sys.path.insert(0, str(ROOT / "testdata/cards"))
    sys.path.insert(0, str(ROOT / "tool"))
    import draw_cards as cards
    from PIL import Image, ImageDraw

    target = pathlib.Path(folder, CHAT)
    target.mkdir(parents=True)
    with open(ROOT / "testdata/people_photos.csv", encoding="utf-8", newline="") as file:
        people = [row["id"] for row in csv.DictReader(file) if row["kind"] in ("one", "two")]

    def write(img, box, lines, face, largest, ink):
        layer = cards.text_layer(lines, face, box[2] - box[0], box[3] - box[1], largest, ink, rng)
        return cards.place(img, layer, box)

    notes, met = {}, 0
    with open(WORDS, encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    for at, row in enumerate(rows):
        rng = random.Random(row["id"])
        w, h = rng.choice(SIZES)
        ground, band, ink, on_band = rng.choice(COLOURS)
        face = rng.choice(cards.PLAIN_FACES)
        title, *lines = row["text"].split(" | ")
        img = Image.new("RGB", (w, h), ground)
        pen = ImageDraw.Draw(img)
        # Large pale shapes, as such posters have them behind the words.
        for _ in range(rng.randint(0, 4)):
            r, x, y = rng.randint(w // 8, w // 3), rng.randint(0, w), rng.randint(h // 4, h)
            pen.ellipse((x - r, y - r, x + r, y + r), fill=tuple(int(g * 0.93 + b * 0.07) for g, b in zip(ground, band)))
        head = int(h * rng.uniform(0.2, 0.3))
        pen.rectangle((0, 0, w, head), fill=band)
        foot = h
        last = lines.pop() if len(lines) > 2 and rng.random() < 0.6 else None
        if last:
            foot = int(h * 0.88)
            pen.rectangle((0, foot, w, h), fill=band)
        right, person = w, {}
        if row["person"] == "yes":
            # A small portrait beside the words.
            side = int(w * 0.3)
            right = w - side - w // 20
            person = {"photo": people[met % len(people)], "at": [right, head + (foot - head - side) // 2], "side": side}
            met += 1
        gap = w // 18
        img = write(img, (gap, head // 10, w - gap, head * 9 // 10), [(title, 1)],
                    rng.choice((face, face, "lobster")), w // 7, on_band)
        body = [(line, 1.25 if i == 0 else 1) for i, line in enumerate(lines)]
        img = write(img, (gap, head + gap // 2, right - gap, foot - gap // 2), body, face, w // 15, ink)
        if last:
            img = write(img, (gap, foot + h // 100, w - gap, h - h // 100), [(last, 1)], face, w // 18, on_band)
        name = f"IMG-{row['date'].replace('-', '')}-WA{at:04}.jpg"
        # As WhatsApp sends it, without camera details.
        img.save(target / name, quality=rng.choice((60, 70, 80)))
        notes[name] = {key: row[key] for key in ("id", "group", "kind", "language", "person")} | person
    pathlib.Path(folder, "notes.json").write_text(json.dumps(notes))
    print(f"{len(notes)} images")


def photos(folder):
    sys.path.insert(0, str(ROOT / "tool"))
    from PIL import Image
    from people_photos import SOURCE

    notes = json.loads(pathlib.Path(folder, "notes.json").read_text())
    for name, note in notes.items():
        if "photo" not in note:
            continue
        with urllib.request.urlopen(SOURCE.format(note["photo"]), timeout=60) as answer:
            picture = Image.open(io.BytesIO(answer.read())).convert("RGB")
        picture.thumbnail((note["side"], note["side"]))
        with Image.open(pathlib.Path(folder, CHAT, name)) as file:
            img = file.convert("RGB")
        x, y = note["at"]
        img.paste(picture, (x, y + (note["side"] - picture.height) // 2))
        img.save(pathlib.Path(folder, CHAT, name), quality=80)


def score(folder, found):
    notes = json.loads(pathlib.Path(folder, "notes.json").read_text())
    said = {}
    for line in pathlib.Path(found).read_text(encoding="utf-8").splitlines():
        if line.startswith("{"):
            row = json.loads(line)
            said[row["name"]] = row
    missing = notes.keys() - said.keys()
    if missing:
        sys.exit(f"::error::The app said nothing about {len(missing)} images, such as {min(missing)}.")
    counts, wrong, twice, ticked = {}, [], [], []
    for name, note in notes.items():
        row = said[name]
        there = row["poster"]
        if note["group"] == "poster":
            for part in (note["kind"], note["language"], "with a person" if note["person"] else "without"):
                count = counts.setdefault(part, [0, 0])
                count[0] += there
                count[1] += 1
        elif there:
            wrong.append(note["id"])
        if there and row["shelf"]:
            twice.append(note["id"])
        if row["ticked"] and (there or note["group"] == "poster"):
            ticked.append(note["id"])
        if there != (note["group"] == "poster"):
            print(f"{'WRONG ' if there else 'missed'} {note['id']} {note['kind']} {row['shelf']} "
                  f"{' '.join(row['guards'])} {row['looks']}")
    for part, (there, count) in counts.items():
        print(f"{part}: {there} of {count}")
    posters = [n for n, note in notes.items() if note["group"] == "poster"]
    good = sum(said[name]["poster"] for name in posters)
    print(f"{good} of {len(posters)} posters stand there, and {len(wrong)} of {len(notes) - len(posters)} others")
    if wrong or twice or ticked:
        sys.exit(f"::error::Must not stand there: {wrong}. On a shelf as well: {twice}. Ticked: {ticked}")
    if good * 100 < 75 * len(posters):
        sys.exit("::error::Fewer than 75 of 100 posters stand there.")


if __name__ == "__main__":
    {"draw": draw, "photos": photos, "score": score}[sys.argv[1]](*sys.argv[2:])
