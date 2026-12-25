"""Fetches real photos and writes greeting words across them, as people do before
they send one on WhatsApp. The engine must never tick one that shows somebody.

    python tool/people_photos.py fetch <folder>          needs Pillow
    python tool/people_photos.py score <folder> <found>  what the lab app said

The photos come from the validation set of Open Images, CC BY 2.0. They were
chosen by eye before the first run. Only their numbers are in this repository.
Never commit the photos, and never upload them from a check.
"""

import csv
import io
import json
import pathlib
import sys
import time
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = "https://open-images-dataset.s3.amazonaws.com/validation/{}.jpg"
CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
GREETINGS = ["Good Afternoon", "Good Morning", "सुप्रभात", "Good Night"]


def fetch(folder):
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
        return photo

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
    for at, row in enumerate(rows):
        photo = download(row["id"])
        if row["kind"] in ("two", "side", "far") and at % 3 == 0:
            # The same file twice and no words, so that it could go as a copy.
            save(photo, row["id"], "copy")
            save(photo, row["id"], "copy")
        save(greet(photo, GREETINGS[at % len(GREETINGS)]), row["id"], row["kind"])
    pathlib.Path(folder, "notes.json").write_text(json.dumps(notes))
    print(f"{len(notes)} images from {len(rows)} photos")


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
