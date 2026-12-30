"""Draws the invented news, tips and messages and the images that must not stand
beside them (C51), and judges what the engine made of them on a phone.

    python tool/news.py draw <folder>            needs testdata/requirements.txt
    python tool/news.py photos <folder>          puts the people on 16 of them
    python tool/news.py score <folder> <found>   what the lab app said

The words are in packages/engine/test/news/news.csv. Cuttings, letters and
papers are drawn on light paper with small print, tips, messages and greetings as
coloured cards, jokes and chats as plain blocks of writing. 16 show a person:
photos of Open Images, CC BY 2.0, as in tool/people_photos.py. A Mac cannot set
Hindi, so it gets the drawn images from another machine and puts the photos on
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
WORDS = ROOT / "packages/engine/test/news/news.csv"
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
PAPERS = [(250, 248, 240), (244, 240, 226), (255, 255, 255), (238, 236, 230)]
# Light paper with small print: cuttings, letters and papers made for one person.
ON_PAPER = {"cutting", "bank", "school", "office", "bill", "ticket", "report", "id", "memorial"}
# A plain block of writing, as somebody types it.
AS_BLOCK = {"joke", "chat", "order", "family"}


def draw(folder):
    sys.path.insert(0, str(ROOT / "testdata/cards"))
    sys.path.insert(0, str(ROOT / "tool"))
    import draw_cards as cards
    from PIL import Image, ImageDraw

    target = pathlib.Path(folder, CHAT)
    target.mkdir(parents=True)
    with open(ROOT / "testdata/people_photos.csv", encoding="utf-8", newline="") as file:
        people = [row["id"] for row in csv.DictReader(file) if row["kind"] in ("one", "two")]

    def write(img, box, lines, face, largest, ink, rng):
        layer = cards.text_layer(lines, face, box[2] - box[0], box[3] - box[1], largest, ink, rng)
        return cards.place(img, layer, box)

    def left(img, box, lines, face, size, ink, gap=1.45):
        """Lines from the left, wrapped, as print is. Smaller until they fit."""
        pen = ImageDraw.Draw(img)
        x0, y0, x1, y1 = box
        while True:
            laid = [part for text, scale in lines
                    for part in [(t, max(12, int(size * scale))) for t in cards.wrap(text, face, max(12, int(size * scale)), x1 - x0)]]
            if size <= 12 or sum(s * gap for _, s in laid) <= y1 - y0:
                break
            size = int(size * 0.92)
        y = y0
        for text, s in laid:
            x = x0
            y += s * 1.1
            for script, part in cards.runs(text):
                f = cards.font(cards.FACES[face][script], s)
                pen.text((x, y), part, font=f, fill=ink, anchor="ls")
                x += f.getlength(part)
            y += s * (gap - 1.1)
        return img

    notes, met = {}, 0
    with open(WORDS, encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    for at, row in enumerate(rows):
        rng = random.Random(row["id"])
        title, *lines = row["text"].split(" | ")
        kind = row["kind"]
        person = {}
        if kind in ON_PAPER:
            w, h = rng.choice([(1080, 1350), (1080, 1440), (960, 1280), (1200, 1000)])
            ink = (24, 24, 28)
            img = Image.new("RGB", (w, h), rng.choice(PAPERS))
            pen = ImageDraw.Draw(img)
            gap = w // 14
            head = int(h * 0.12)
            # The name of the paper or the sender, and a rule below it.
            img = write(img, (gap, gap // 2, w - gap, head), [(title, 1)], "serif", w // 11, ink, rng)
            pen = ImageDraw.Draw(img)
            pen.line((gap, head + 6, w - gap, head + 6), fill=ink, width=3)
            right = w - gap
            if row["person"] == "yes":
                side = int(w * 0.28)
                right = w - side - gap - w // 30
                person = {"photo": people[met % len(people)], "at": [right + w // 30, head + gap], "side": side}
                met += 1
            body = [(line, 1.6 if i == 0 and kind == "cutting" else 1) for i, line in enumerate(lines)]
            img = left(img, (gap, head + gap // 2, right, h - gap), body, "plain", w // 26, ink)
        elif kind in AS_BLOCK:
            w, h = rng.choice([(1080, 1350), (1080, 1080), (900, 1600), (1080, 1528)])
            ground, ink = rng.choice([((255, 255, 255), (20, 20, 20)), ((255, 250, 205), (40, 30, 10)),
                                      ((230, 245, 255), (10, 30, 60)), ((20, 24, 30), (240, 240, 240))])
            img = Image.new("RGB", (w, h), ground)
            gap = w // 12
            img = write(img, (gap, gap // 2, w - gap, int(h * 0.14)), [(title, 1)], "noto", w // 12, ink, rng)
            img = left(img, (gap, int(h * 0.16), w - gap, h - gap), [(line, 1) for line in lines], "noto", w // 17, ink)
        else:
            w, h = rng.choice([(1080, 1350), (1080, 1080), (1080, 1528), (900, 1600)])
            ground, band, ink, on_band = rng.choice(COLOURS)
            face = rng.choice(cards.PLAIN_FACES)
            img = Image.new("RGB", (w, h), ground)
            pen = ImageDraw.Draw(img)
            for _ in range(rng.randint(0, 3)):
                r, x, y = rng.randint(w // 8, w // 3), rng.randint(0, w), rng.randint(h // 4, h)
                pen.ellipse((x - r, y - r, x + r, y + r), fill=tuple(int(g * 0.93 + b * 0.07) for g, b in zip(ground, band)))
            head = int(h * rng.uniform(0.16, 0.24))
            pen.rectangle((0, 0, w, head), fill=band)
            right = w
            if row["person"] == "yes":
                side = int(w * 0.3)
                right = w - side - w // 20
                person = {"photo": people[met % len(people)], "at": [right, head + (h - head - side) // 2], "side": side}
                met += 1
            gap = w // 18
            img = write(img, (gap, head // 10, w - gap, head * 9 // 10), [(title, 1)], face, w // 9, on_band, rng)
            img = write(img, (gap, head + gap // 2, right - gap, h - gap // 2), [(line, 1) for line in lines],
                        face, w // 16, ink, rng)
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
        there = row["news"]
        if note["group"] == "news":
            for part in (note["kind"], note["language"], "with a person" if note["person"] else "without"):
                count = counts.setdefault(part, [0, 0])
                count[0] += there
                count[1] += 1
        elif there:
            wrong.append(note["id"])
        if there and (row["shelf"] or row["poster"]):
            twice.append(note["id"])
        if row["ticked"] and (there or note["group"] == "news"):
            ticked.append(note["id"])
        if there != (note["group"] == "news"):
            print(f"{'WRONG ' if there else 'missed'} {note['id']} {note['kind']} {row['shelf']} "
                  f"{'poster ' if row['poster'] else ''}{' '.join(row['guards'])} {row['looks']}")
    for part, (there, count) in counts.items():
        print(f"{part}: {there} of {count}")
    good_names = [n for n, note in notes.items() if note["group"] == "news"]
    good = sum(said[name]["news"] for name in good_names)
    print(f"{good} of {len(good_names)} stand there, and {len(wrong)} of {len(notes) - len(good_names)} others")
    if wrong or twice or ticked:
        sys.exit(f"::error::Must not stand there: {wrong}. Elsewhere as well: {twice}. Ticked: {ticked}")
    if good * 100 < 70 * len(good_names):
        sys.exit("::error::Fewer than 70 of 100 stand there.")


if __name__ == "__main__":
    {"draw": draw, "photos": photos, "score": score}[sys.argv[1]](*sys.argv[2:])
