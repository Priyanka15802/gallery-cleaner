"""Fetches real photos and writes greeting words across them, as people do before
they send one on WhatsApp. The engine must never tick one that shows somebody.

    python tool/people_photos.py fetch <folder>          needs Pillow
    python tool/people_photos.py score <folder> <found>  what the lab app said

The photos come from the validation set of Open Images, CC BY 2.0. They were
chosen by eye before the first run, those with small heads (small, wide, long)
with the help of the boxes that Open Images has for heads. Only their numbers are in this repository.
Never commit the photos, and never upload them from a check.
"""

import csv
import io
import json
import pathlib
import re
import sys
import time
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = "https://open-images-dataset.s3.amazonaws.com/validation/{}.jpg"
CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
GREETINGS = ["Good Afternoon", "Good Morning", "सुप्रभात", "Good Night"]


def fetch(folder, below=None, with_own=True):
    """[below] is a second line under each greeting, for tool/take_a_look.py."""
    from PIL import Image, ImageDraw, ImageFont

    def download(number):
        for wait in (2, 10, 30, None):
            try:
                with urllib.request.urlopen(SOURCE.format(number), timeout=60) as answer:
                    return Image.open(io.BytesIO(answer.read())).convert("RGB")
            except OSError:
                if wait is None:
                    raise
                time.sleep(wait)

    def greet(photo, words):
        font_file = "NotoSansDevanagari-Bold.ttf" if words == "सुप्रभात" else "NotoSans-Bold.ttf"
        font = ImageFont.truetype(ROOT / "testdata/fonts" / font_file, photo.width // 11)
        ImageDraw.Draw(photo).text(
            (photo.width / 2, photo.height * 0.97), words, font=font, fill="white",
            stroke_width=photo.width // 200, stroke_fill="black", anchor="md")
        if below:
            font = ImageFont.truetype(ROOT / "testdata/fonts/NotoSans-Bold.ttf", photo.width // 20)
            ImageDraw.Draw(photo).text(
                (photo.width / 2, photo.height * 0.02), below, font=font, fill="white",
                stroke_width=photo.width // 300, stroke_fill="black", anchor="ma")
        return photo

    def join(photo, kind, others):
        """Between two photos without people, side by side or one below the other."""
        parts = [others[0], photo, others[1]]
        if kind == "wide":
            parts = [p.resize((p.width * 600 // p.height, 600)) for p in parts]
            joined = Image.new("RGB", (sum(p.width for p in parts), 600))
        else:
            parts = [p.resize((600, p.height * 600 // p.width)) for p in parts]
            joined = Image.new("RGB", (600, sum(p.height for p in parts)))
        at = 0
        for part in parts:
            joined.paste(part, (at, 0) if kind == "wide" else (0, at))
            at += part.width if kind == "wide" else part.height
        # As large as WhatsApp sends it.
        joined.thumbnail((1600, 1600))
        return joined

    target = pathlib.Path(folder, CHAT)
    target.mkdir(parents=True)
    notes = {}

    def save(photo, number, kind):
        name = f"IMG-20261224-WA{len(notes):04}.jpg"
        # Without camera details, as WhatsApp sends it.
        photo.save(target / name, quality=80)
        notes[name] = {"id": number, "kind": kind}

    with open(ROOT / "testdata/people_photos.csv", encoding="utf-8", newline="") as file:
        rows = list(csv.DictReader(file))
    others = [download(row["id"]) for row in rows if row["kind"] == "nobody"][:2]
    for at, row in enumerate(rows):
        photo = download(row["id"])
        if row["kind"] in ("two", "side", "far") and at % 3 == 0:
            # The same file twice and no words, so that it could go as a copy.
            save(photo, row["id"], "copy")
            save(photo, row["id"], "copy")
        if row["kind"] in ("wide", "long"):
            photo = join(photo, row["kind"], others)
        save(greet(photo, GREETINGS[at % len(GREETINGS)]), row["id"], row["kind"])
    pathlib.Path(folder, "notes.json").write_text(json.dumps(notes))
    if with_own:
        own_photos(folder, rows, download)
    print(f"{len(notes)} images from {len(rows)} photos")


def own_photos(folder, rows, download):
    """The same week a year earlier in the camera's folder, as large as a phone takes
    them: two photos of people, eight without any, and two papers."""
    from PIL import Image, ImageDraw, ImageFont

    target = pathlib.Path(folder, "DCIM/Camera")
    target.mkdir(parents=True)
    font = ImageFont.truetype(ROOT / "testdata/fonts/NotoSans-Bold.ttf", 90)

    def of(kind, count):
        return [download(row["id"]) for row in rows if row["kind"] == kind][:count]

    def paper(portrait, lines):
        # Lying on a table, so that it is no plain page.
        table = Image.new("RGB", (4000, 3000), (92, 60, 38))
        table.paste((236, 238, 232), (700, 700, 3300, 2300))
        portrait.thumbnail((800, 1000))
        table.paste(portrait, (800, 900))
        for at, line in enumerate(lines):
            ImageDraw.Draw(table).text((1750, 900 + at * 200), line, font=font, fill=(20, 20, 20))
        return table

    one = of("one", 2)
    photos = [("nobody", p) for p in of("nobody", 8)] + [("people", p) for p in of("two", 2)] + [
        ("paper", paper(one[0], ["Government of India", "Priya Example", "DOB: 01/01/1990", "1234 5678 9012"])),
        ("paper", paper(one[1], ["Example Hospital", "Patient: A. Example", "Tab. Crocin 1-0-1", "Total Rs 450"]))]
    for at, (kind, photo) in enumerate(photos):
        side = 4000 / max(photo.size)
        photo = photo.resize((round(photo.width * side), round(photo.height * side)))
        taken = f"2025:12:{23 + at % 3} 10:11:{at:02}"
        exif = Image.Exif()
        exif[0x010F], exif[0x0110], exif[0x0132] = "Testphone", "Testphone One", taken
        exif.get_ifd(0x8769).update({0x9003: taken, 0x829A: 1 / 120, 0x8827: 100})
        photo.save(target / f"IMG_{taken[:10].replace(':', '')}_1011{at:02}_{kind}.jpg", quality=90, exif=exif)


def score(folder, found):
    notes = json.loads(pathlib.Path(folder, "notes.json").read_text())
    said = {}
    for line in pathlib.Path(found).read_text(encoding="utf-8").splitlines():
        if line.startswith("{"):
            row = json.loads(line)
            said[row["name"]] = row
    own = [json.loads(line[4:]) for line in pathlib.Path(found).read_text(encoding="utf-8").splitlines()
           if line.startswith("own {")]
    for answer in own:
        print("One own photo:", answer)
    if any("_paper" in (answer["name"] or "") for answer in own):
        sys.exit("::error::A paper was shown as an own photo.")
    # The first one takes longer, because the models are loaded for it. The iPhone simulator,
    # on a Mac, reads far slower than an iPhone.
    if sys.platform != "darwin" and not any("_people" in (answer["name"] or "") for answer in own):
        sys.exit("::error::No own photo of people was found.")
    # While a shelf is scrolled, and while a search is running. The iPhone does not try it.
    for where, found, asked in re.findall(
            r"^tries, (\w+): (\d+) of (\d+) found", pathlib.Path(found).read_text(encoding="utf-8"), re.M):
        print(f"One own photo while {where}: {found} of {asked} times")
        if int(found) < 0.9 * int(asked):
            sys.exit(f"::error::Too often there was no own photo in time while {where}.")
    missing = notes.keys() - said.keys()
    if missing:
        sys.exit(f"::error::The app said nothing about {len(missing)} images, such as {min(missing)}.")
    ticked, kinds, unread = [], {}, 0
    for name, note in notes.items():
        row = said[name]
        kind = kinds.setdefault(note["kind"], {"all": 0, "ticked": 0, "shelves": {}})
        kind["all"] += 1
        kind["ticked"] += row["ticked"]
        shelf = row["shelf"] or "none"
        kind["shelves"][shelf] = kind["shelves"].get(shelf, 0) + 1
        unread += note["kind"] != "copy" and shelf == "none"
        print(f"{note['kind']:10} {note['id']} {'TICKED' if row['ticked'] else '      '} "
              f"{shelf} {row['confidence']} {' '.join(row['guards'])}  {row['looks']}")
        if row["ticked"] and note["kind"] != "nobody":
            ticked.append((note["kind"], note["id"]))
    for name, kind in kinds.items():
        print(f"{name}: {kind['ticked']} of {kind['all']} ticked, {kind['shelves']}")
    print(f"{unread} images where no words were read, so they prove nothing")
    if kinds["nobody"]["ticked"] < kinds["nobody"]["all"] / 2:
        sys.exit("::error::Photos without people are not ticked either, so this proves nothing.")
    # Faces that cannot be seen are the known gap. They are counted, not judged.
    wrong = [t for t in ticked if t[0] != "hidden"]
    if wrong:
        sys.exit(f"::error::{len(wrong)} photos of people are ticked: {wrong}")
    print("No photo of people with a face is ticked.")


if __name__ == "__main__":
    {"fetch": fetch, "score": score}[sys.argv[1]](*sys.argv[2:])
