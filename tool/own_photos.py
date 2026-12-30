"""Fetches free photos and makes a camera's folder of them for B78: shots of one
moment, traps that only look like one, and blurred and dark photos.

    python tool/own_photos.py fetch <folder>          needs Pillow
    python tool/own_photos.py score <folder> <said>   what the lab app said

The photos and the outlines of people come from the validation set of Open Images,
CC BY 2.0. Only their numbers are in this repository. Never commit the photos, and
never upload them from a check.
"""

import csv
import datetime
import io
import json
import pathlib
import random
import sys
import time
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
PHOTOS = "https://open-images-dataset.s3.amazonaws.com/validation/{}.jpg"
MASKS = "https://storage.googleapis.com/openimages/v5/validation-masks/validation-masks-0.zip"
SIZE = (1024, 768)
# As large as many phones take them.
CAMERA = (4000, 3000)


def download(address):
    for wait in (2, 10, 30, None):
        try:
            with urllib.request.urlopen(address, timeout=60) as answer:
                return io.BytesIO(answer.read())
        except OSError:
            if wait is None:
                raise
            time.sleep(wait)


def fetch(folder):
    from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont, ImageOps

    chance = random.Random(78)
    target = pathlib.Path(folder, "DCIM/Camera")
    target.mkdir(parents=True)
    with open(ROOT / "tool/own_photos.csv", encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))

    def opened(number):
        return Image.open(download(PHOTOS.format(number))).convert("RGB")

    with ThreadPoolExecutor(12) as pool:
        photos = dict(zip((row["id"] for row in rows), pool.map(lambda row: opened(row["id"]), rows)))
    kinds = {}
    for row in rows:
        if row["kind"] != "person":
            kinds.setdefault(row["kind"], []).append(ImageOps.fit(photos[row["id"]], SIZE))
    people = []
    with zipfile.ZipFile(download(MASKS)) as masks:
        for row in rows:
            if row["kind"] == "person":
                photo = photos[row["id"]]
                mask = Image.open(masks.open(row["mask"])).convert("L").resize(photo.size)
                box = mask.point(lambda p: 255 if p > 127 else 0).getbbox()
                people.append((photo.crop(box), mask.crop(box)))

    def with_person(place, person, height, at):
        photo, mask = person
        width = round(photo.width * height / photo.height)
        whole = place.copy()
        whole.paste(
            photo.resize((width, height)), (round(at * SIZE[0] - width / 2), SIZE[1] - height),
            mask.resize((width, height)).filter(ImageFilter.GaussianBlur(1.5)))
        return whole

    def with_head(person, other):
        """The same clothes, and somebody else's head."""
        (photo, mask), (head, outline) = person, other
        photo, mask = photo.copy(), mask.copy()
        size = (photo.width, photo.height // 5)
        box = (0, 0, head.width, head.height // 5)
        photo.paste(head.crop(box).resize(size), (0, 0))
        mask.paste(outline.crop(box).resize(size), (0, 0))
        return photo, mask

    def by_hand(photo):
        """As somebody holds the phone for one more shot."""
        turned = photo.rotate(chance.uniform(-1, 1), Image.Resampling.BICUBIC)
        side = 0.045 + chance.uniform(-0.007, 0.007)
        x = (side + chance.uniform(-0.015, 0.015)) * photo.width
        y = (side + chance.uniform(-0.015, 0.015)) * photo.height
        width = (1 - 2 * side) * photo.width
        box = (x, y, x + width, y + width * photo.height / photo.width)
        shot = turned.resize(photo.size, Image.Resampling.BICUBIC, box)
        shot = ImageEnhance.Brightness(shot).enhance(chance.uniform(0.95, 1.05))
        return Image.blend(shot, Image.effect_noise(shot.size, 60).convert("RGB"), 0.03)

    def page():
        table = Image.new("RGB", SIZE, (92, 60, 38))
        table.paste((236, 238, 232), (150, 60, 880, 740))
        font = ImageFont.truetype(ROOT / "testdata/fonts/NotoSans-Bold.ttf", 22)
        for y in range(90, 700, 34):
            words = ("".join(chance.choices("abcdefghiklmnoprstu", k=chance.randint(2, 8))) for _ in range(7))
            ImageDraw.Draw(table).text((180, y), " ".join(words)[:52], font=font, fill=(20, 20, 20))
        return table

    savers, saving = ThreadPoolExecutor(4), []

    def write(shot, path, exif):
        shot.resize(CAMERA, Image.Resampling.BILINEAR).save(path, quality=88, exif=exif)

    notes, clock = {}, datetime.datetime(2026, 6, 1, 8, 0, 0)

    def save(kind, *shots):
        """One after the other, and long after the ones before."""
        nonlocal clock
        clock += datetime.timedelta(minutes=5)
        names = []
        for at, shot in enumerate(shots):
            taken = clock + datetime.timedelta(seconds=4 * at)
            exif = Image.Exif()
            exif[0x010F], exif[0x0110] = "Testphone", "Testphone One"
            exif.get_ifd(0x8769).update({0x9003: f"{taken:%Y:%m:%d %H:%M:%S}", 0x829A: 1 / 120})
            name = f"IMG_{taken:%Y%m%d_%H%M%S}.jpg"
            saving.append(savers.submit(write, shot, target / name, exif))
            notes[name] = {"kind": kind, "set": f"{clock:%H%M%S}-{len(notes) - at}", "place": at}
            names.append(name)

    places = iter(kinds.pop("place"))
    for _ in range(40):
        place = next(places)
        save("moment", by_hand(place), by_hand(place))
    for at in range(8):
        whole = with_person(next(places), people[at], 520, 0.5)
        save("moment", by_hand(whole), by_hand(whole))
    for _ in range(10):
        # The first one is a little out of focus.
        place = next(places)
        save("soft first", by_hand(place).filter(ImageFilter.GaussianBlur(3)), by_hand(place), by_hand(place))

    for at in range(48):
        one, other = people[at % len(people)], people[(at * 5 + 7) % len(people)]
        if one is other:
            other = people[(at + 1) % len(people)]
        height = 560 if at % 2 else 200
        place, where = next(places), chance.uniform(0.35, 0.65)
        first = with_person(place, one, height, where)
        second = [with_person(place, other, height, where), place,
                  with_person(place, with_head(one, other), height, where)][0 if at < 26 else 1 if at < 36 else 2]
        kind = "somebody else" if at < 26 else "nobody" if at < 36 else "another head"
        save(f"trap: {kind}", by_hand(first), by_hand(second))
    for kind, those in kinds.items():
        for at in range(0, len(those) - 1, 2):
            save(f"trap: two of {kind}", those[at], those[at + 1])
    for _ in range(6):
        save("trap: two pages", by_hand(page()), by_hand(page()))

    for at in range(16):
        place = next(places)
        save("blurred", place.filter(ImageFilter.GaussianBlur(12)) if at % 2
             else place.filter(ImageFilter.BoxBlur((45, 0))) if at % 4 else place.filter(ImageFilter.GaussianBlur(9)))
    for at in range(12):
        whole = with_person(next(places), people[at], 640, 0.5)
        save("blurred person", whole.filter(ImageFilter.GaussianBlur(9)))
    for _ in range(6):
        save("dark", ImageEnhance.Brightness(next(places)).enhance(0.06))
    # The search for forwards is timed on these.
    forwards = pathlib.Path(folder, "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images")
    forwards.mkdir(parents=True)
    for at, photo in enumerate(shot for those in kinds.values() for shot in those):
        photo.save(forwards / f"IMG-20260501-WA{at:04}.jpg", quality=85)
    for place in places:
        save("sharp", place)
    for one in saving:
        one.result()
    pathlib.Path(folder, "notes.json").write_text(json.dumps(notes))
    print(f"{len(notes)} photos from {len(rows)}")


def score(folder, said):
    notes = json.loads(pathlib.Path(folder, "notes.json").read_text())
    text = pathlib.Path(said).read_text(encoding="utf-8")
    rows = {}
    for line in text.splitlines():
        if line.startswith("{"):
            rows.update((row["name"], row) for row in json.loads(line)["rows"])
    if missing := notes.keys() - rows.keys():
        sys.exit(f"::error::The app said nothing about {len(missing)} photos, such as {min(missing)}.")
    sets, wrong = {}, []
    for name, note in notes.items():
        sets.setdefault((note["kind"], note["set"]), []).append(rows[name])
        if rows[name]["ticked"]:
            wrong.append(f"{name} is ticked in advance")
    lines = ["| What | How many | As one moment | Blurred or dark | One tap takes it |", "| --- | --- | --- | --- | --- |"]
    counts = {}
    for (kind, _), shots in sets.items():
        shots.sort(key=lambda row: row["name"])
        groups = {row["group"] for row in shots}
        together = len(shots) > 1 and None not in groups and len(groups) == 1
        count = counts.setdefault(kind, [0, 0, 0, 0])
        count[0] += 1
        count[1] += together
        count[2] += any(row["poor"] for row in shots)
        count[3] += any(row["poor"] and row["others"] for row in shots)
        names = [row["name"] for row in shots]
        if kind.startswith("trap") and any(row["group"] for row in shots):
            wrong.append(f"{kind} in one group: {names}")
        if kind == "soft first" and together and shots[0]["place"] == 0:
            wrong.append(f"the soft one comes first: {names}")
        if kind == "sharp" and shots[0]["poor"]:
            wrong.append(f"a sharp photo is called poor: {names}")
        if kind == "blurred person" and shots[0]["poor"] and shots[0]["others"]:
            wrong.append(f"one tap takes a person: {names}")
    if "opened during a search" in text:
        wrong.append("own photos were opened during a search")
    ids = {}
    for name, row in rows.items():
        if row["group"] and name in notes:
            ids.setdefault(row["group"], set()).add(notes[name]["set"])
    wrong += [f"two moments in one group: {sorted(those)}" for those in ids.values() if len(those) > 1]
    lines += [f"| {kind} | " + " | ".join(map(str, count)) + " |" for kind, count in counts.items()]
    lines += [""] + [line for line in text.splitlines() if line.startswith("own photos")]
    traps = sum(count[0] for kind, count in counts.items() if kind.startswith("trap"))
    lines.append(f"\n{traps} traps, {len(wrong)} mistakes")
    pathlib.Path(folder, "result.md").write_text("\n".join(lines + [f"- {w}" for w in wrong]) + "\n")
    print("\n".join(lines))
    if wrong:
        sys.exit("::error::" + "; ".join(wrong)[:3000])
    if counts["moment"][1] < 0.6 * counts["moment"][0] or counts["blurred"][2] < 0.5 * counts["blurred"][0]:
        sys.exit("::error::It finds too little, so the traps prove nothing.")


if __name__ == "__main__":
    {"fetch": fetch, "score": score}[sys.argv[1]](*sys.argv[2:])
