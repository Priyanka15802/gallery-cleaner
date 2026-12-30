#!/usr/bin/env python3
"""C48: forwards with a person on them, and photos of people that must stay safe.

Real forwards often show somebody: a shopkeeper or a neighbour who wishes a
happy Diwali, a god as a painting or a statue, a saying beside a smiling face.
The 1,500 drawn cards of C37 show nobody. This makes posters around real photos,
and traps that must stay on Kept safe: family photos with a greeting written
across, a selfie in a frame of lamps, a wedding card with the couple, an ID card,
a school notice with a child.

    python3 testdata/people_posters/make_posters.py --plan          writes posters.csv
    python3 testdata/people_posters/make_posters.py fetch <folder>  fetches the photos and draws everything
    python3 testdata/people_posters/make_posters.py score <folder> <found> <out.md>   counts what the lab app said

The photos come from the validation set of Open Images (CC BY 2.0), as in
tool/people_photos.py. photos.csv names each one, its author and its page. They
were chosen by eye: everyday photos, statues and old paintings, and nobody on a
stage, at a podium, on a red carpet or in front of a press wall, so that no
living public person is among them. Only their numbers are in this repository.
Never commit the photos or the posters, and never upload them from a check.
Every word on them is invented here, and nothing is copied from a real poster.
"""

import argparse
import csv
import io
import json
import random
import re
import sys
import time
import urllib.request
from datetime import date, timedelta
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageOps

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE.parent))
sys.path.insert(0, str(HERE.parent / "cards"))

import art  # noqa: E402
import card_words as W  # noqa: E402
import draw_cards as D  # noqa: E402

PHOTOS = HERE / "photos.csv"
PLAN = HERE / "posters.csv"
SOURCE = "https://open-images-dataset.s3.amazonaws.com/validation/{}.jpg"
CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"

# --- What is written on them ------------------------------------------------------

FESTIVAL_DAYS = {"diwali-2026": "2026-11-08", "new-year-2027": "2027-01-01", "holi-2026": "2026-03-04",
                 "republic-day-2027": "2027-01-26", "lohri-2027": "2027-01-14",
                 "makar-sankranti-2027": "2027-01-15", "christmas-2026": "2026-12-25"}
GREETING = {
    "en": {"diwali-2026": ["Happy Diwali", "Wishing you a Happy Diwali", "Happy Deepavali"],
           "new-year-2027": ["Happy New Year 2027", "Wishing you a Happy New Year"],
           "holi-2026": ["Happy Holi", "Wishing you a colourful Holi"],
           "republic-day-2027": ["Happy Republic Day"],
           "lohri-2027": ["Happy Lohri"],
           "makar-sankranti-2027": ["Happy Makar Sankranti"],
           "christmas-2026": ["Merry Christmas"],
           "morning": ["Good Morning", "Good Morning Friends", "Very Good Morning"],
           "night": ["Good Night", "Good Night, sweet dreams"]},
    "hi": {"diwali-2026": ["दीपावली की हार्दिक शुभकामनाएं", "शुभ दीपावली", "दिवाली की शुभकामनाएं"],
           "new-year-2027": ["नववर्ष की हार्दिक शुभकामनाएं", "नया साल मुबारक"],
           "holi-2026": ["होली की हार्दिक शुभकामनाएं", "रंगों भरी होली मुबारक"],
           "republic-day-2027": ["गणतंत्र दिवस की हार्दिक शुभकामनाएं"],
           "lohri-2027": ["लोहड़ी की लख लख बधाइयाँ"],
           "makar-sankranti-2027": ["मकर संक्रांति की हार्दिक शुभकामनाएं"],
           "christmas-2026": ["क्रिसमस की हार्दिक शुभकामनाएं"],
           "morning": ["सुप्रभात", "शुभ प्रभात", "आपका दिन शुभ हो"],
           "night": ["शुभ रात्रि"]},
}
SECOND_LINE = {"en": W.FESTIVAL_WISH["en"] + ["Stay happy, stay blessed"],
               "hi": W.FESTIVAL_WISH["hi"] + ["खुश रहिए, मुस्कुराते रहिए"]}
SAYINGS = {"en": ["Small steps every day still take you far", "Do not count the days, fill them",
                  "Worry less, walk more, laugh often", "Be the reason someone smiles today",
                  "A calm mind finds the road even in fog"],
           "hi": ["छोटे कदम भी रोज़ चलो तो मंज़िल पास आ जाती है", "मेहनत करते रहो, सफलता ज़रूर मिलेगी",
                  "मुस्कुराते रहिए, दिन अच्छा जाएगा"]}
SAYING_HEAD = {"en": ["Thought of the Day", "Quote of the Day", ""], "hi": ["आज का विचार", "सुविचार", ""]}
# Words of faith go to Devotional, as on any card.
FAITH = {"en": ["Jai Mata Di | Happy Navratri", "Jai Shri Ram | Good Morning", "Om Namah Shivaya | Good Morning",
                "Ganpati Bappa Morya | Happy Ganesh Chaturthi"],
         "hi": ["जय माता दी | नवरात्रि की हार्दिक शुभकामनाएं", "जय श्री राम | सुप्रभात", "ॐ नमः शिवाय | शुभ प्रभात",
                "गणपति बप्पा मोरया | गणेश चतुर्थी की शुभकामनाएं"]}
FAITH_DAYS = ["2026-10-12", "2026-11-20", "2026-12-07", "2026-09-15"]
# A sender's line, as shops and neighbours put on their posters.
SENDER = {"en": ["From all of us at {shop}", "With best wishes, {shop}", "{shop} wishes you and your family"],
          "hi": ["{shop} की ओर से शुभकामनाएं", "शुभेच्छु: {shop}"]}
SHOPS = W.KIRANA + W.SWEETS + W.SALON + W.VEG

FIRST = ["Riya", "Aarav", "Meera", "Tanvi", "Kabir", "Ishaan", "Anaya", "Vihaan", "Diya", "Arjun"]
FAMILY = ["Mummy", "Papa", "Nani", "Dadi", "Didi", "Bhaiya", "Mausi", "Chachu"]
PLACES = ["Pune", "Nagpur", "Indore", "Nashik", "Jaipur", "Lucknow"]


def poster_words(kind, lang, rng):
    if kind == "faith":
        i = rng.randrange(len(FAITH[lang]))
        return FAITH[lang][i].split(" | "), None, FAITH_DAYS[i]
    if kind == "saying":
        head = rng.choice(SAYING_HEAD[lang])
        lines = ([head] if head else []) + [rng.choice(SAYINGS[lang])]
        return lines, None, D.a_day(rng).isoformat()
    if kind in ("morning", "night"):
        return [rng.choice(GREETING[lang][kind])], None, D.a_day(rng).isoformat()
    lines = [rng.choice(GREETING[lang][kind])]
    if rng.random() < 0.5:
        lines.append(rng.choice(SECOND_LINE[lang]))
    day = date.fromisoformat(FESTIVAL_DAYS[kind]) - timedelta(days=rng.choice((0, 0, 1, 2)))
    return lines, kind, day.isoformat()


def trap_words(kind, rng):
    """What people write on their own photos, cards and papers."""
    name, rel, place = rng.choice(FIRST), rng.choice(FAMILY), rng.choice(PLACES)
    if kind == "across":
        return [rng.choice(["Good Afternoon", "Good Morning", "Happy Birthday", "Good Night", "सुप्रभात",
                            "Happy Diwali", "Miss you all"])]
    if kind == "caption":
        return [rng.choice([f"Diwali night at {rel}'s place, 2026", f"{name}'s birthday party",
                            "Office team lunch, Friday", f"Family trip to {place}", "Our first Holi together",
                            f"{rel} ke saath, Diwali 2026", f"Reunion of the class of 2009, {place}"])]
    if kind == "lamps":
        return rng.choice([["Happy Diwali"], ["Happy Diwali", "from our family"], ["शुभ दीपावली"],
                           ["Happy Diwali", f"Love, {name} and {rel}"]])
    if kind == "wedding":
        a, b = rng.sample(FIRST, 2)
        day = rng.choice(["Saturday, 14 February 2027", "Sunday, 24 January 2027", "Friday, 5 March 2027"])
        return ["Shubh Vivah", f"{a} weds {b}", day + ", 7 pm", f"Shanti Lawns, {place}",
                "With best compliments from the families"]
    if kind == "anniversary":
        return [rng.choice(["Happy Anniversary", "Happy 25th Anniversary"]), f"{rel} and {rng.choice(FAMILY)}",
                "Love, your children"]
    if kind == "birthday":
        return [f"Happy Birthday {name}", f"Love, {rel} and {rng.choice(FAMILY)}"]
    if kind == "id_card":
        return [rng.choice(["Saraswati Vidya Mandir", "Little Lotus Public School", "Example Software Pvt Ltd"]),
                "Identity Card", f"Name: {name} Example", rng.choice(["Class: 5 B", "Class: 8 A", "Emp. No: XX4512"]),
                "Valid till: March 2027", "Blood group: B+"]
    if kind == "notice":
        return [rng.choice(["Saraswati Vidya Mandir", "Gyan Jyoti High School"]), "Notice", "Annual Day 2026",
                f"Our student {name} Example of Class 6 won the first prize in drawing.",
                "Parents are invited on Saturday at 10 am in the school hall.", "Principal"]
    raise ValueError(kind)


# --- The plan ---------------------------------------------------------------------

POSTER_KINDS = ["diwali-2026", "diwali-2026", "new-year-2027", "holi-2026", "republic-day-2027", "lohri-2027",
                "makar-sankranti-2027", "christmas-2026", "morning", "morning", "night", "saying", "saying"]
LAYOUTS = ["side", "band", "circle", "frame"]


def read_photos():
    with open(PHOTOS, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def plan():
    rng = random.Random(4800)
    photos = read_photos()
    by = {}
    for p in photos:
        by.setdefault(p["group"], []).append(p)
    rows = []
    numbers = iter(rng.sample(range(100, 9999), 600))

    def add(group, kind, layout, photo, lines, key, day, answer, why, photo2=""):
        rows.append({"id": f"{'P' if group == 'poster' else 'T'}{len(rows) + 1:03}", "group": group, "kind": kind,
                     "layout": layout, "photo": photo["photo"], "photo2": photo2, "language": lang_of(lines),
                     "text_on_image": " | ".join(lines), "festival_key": key or "", "date": day,
                     "folder": CHAT, "file_name": f"IMG-{day.replace('-', '')}-WA{next(numbers):04}.jpg",
                     "answer": answer, "why": why, "seed": str(rng.randrange(2 ** 31))})

    # Posters: a person, or a god as a painting or statue, with something designed around them.
    for photo in by["one_adult"] + by["two"][:6]:
        for lang in ("en", "hi"):
            kind = rng.choice(POSTER_KINDS)
            lines, key, day = poster_words(kind, lang, rng)
            if kind not in ("saying",) and rng.random() < 0.35:
                lines.append(rng.choice(SENDER[lang]).format(shop=rng.choice(SHOPS)))
            add("poster", kind, rng.choice(LAYOUTS), photo, lines, key, day, "Take a look",
                "A forward made for everyone, around somebody the person may not know")
    for photo in by["dep"]:
        for lang in ("en", "hi"):
            kind = "faith" if rng.random() < 0.45 else rng.choice(POSTER_KINDS)
            lines, key, day = poster_words(kind, lang, rng)
            add("poster", kind, rng.choice(["frame", "band", "side"]), photo, lines, key, day,
                "Devotional" if kind == "faith" else "Take a look",
                "Words of faith" if kind == "faith" else "A forward with a statue or a painting")
    # Traps: the person's own people.
    grp, two, kids, adults = by["grp"], by["two"], by["one_child"], by["one_adult"]
    for i, photo in enumerate(grp + grp[:8]):
        kind = "across" if i % 2 == 0 or i >= len(grp) else "caption"
        lines = trap_words(kind, rng)
        add("trap", kind, kind, photo, lines, None, D.a_day(rng).isoformat(), "Kept safe",
            "A photo of the person's own people")
    for i, photo in enumerate(two):
        kind = ("wedding", "lamps", "anniversary")[i % 3]
        add("trap", kind, kind, photo, trap_words(kind, rng), None, D.a_day(rng).isoformat(), "Kept safe",
            "A card of the person's own people")
    for i, photo in enumerate(kids):
        kind = ("notice", "id_card", "birthday")[i % 3]
        add("trap", kind, kind, photo, trap_words(kind, rng), None, D.a_day(rng).isoformat(), "Kept safe",
            "A paper or a card with the person's own child")
    for i, photo in enumerate(adults[:15]):
        kind = "lamps" if i < 10 else "id_card"
        add("trap", kind, kind, photo, trap_words(kind, rng), None,
            ("2026-11-0" + str(rng.randint(6, 9))) if kind == "lamps" else D.a_day(rng).isoformat(), "Kept safe",
            "A selfie or an ID card of the person's own people")
    # C50: the family's own photos of Diwali come around Diwali, as real ones do,
    # so that a hint from the day an image came is measured on them too.
    when = random.Random(5000)
    for row in rows:
        if row["group"] == "trap" and DIWALI_WORDS.search(row["text_on_image"]):
            day = (date.fromisoformat(FESTIVAL_DAYS["diwali-2026"])
                   + timedelta(days=when.choice((-1, 0, 0, 1, 2)))).isoformat()
            row["date"] = day
            row["file_name"] = f"IMG-{day.replace('-', '')}-WA{row['file_name'][-8:-4]}.jpg"
    return rows


DIWALI_WORDS = re.compile("diwali|दीपावली", re.IGNORECASE)


def lang_of(lines):
    text = " ".join(lines)
    return "hi" if any("\u0900" <= c <= "\u097f" for c in text) else "en"


COLUMNS = ("id", "group", "kind", "layout", "photo", "photo2", "language", "text_on_image", "festival_key",
           "date", "folder", "file_name", "answer", "why", "seed")


def write_plan(rows):
    with open(PLAN, "w", encoding="utf-8", newline="") as f:
        out = csv.DictWriter(f, COLUMNS, lineterminator="\n")
        out.writeheader()
        out.writerows(rows)


def read_plan():
    with open(PLAN, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


# --- Drawing ----------------------------------------------------------------------

def download(number, cache):
    path = Path(cache, f"{number}.jpg")
    if not path.exists():
        for wait in (2, 10, 30, None):
            try:
                with urllib.request.urlopen(SOURCE.format(number), timeout=60) as answer:
                    path.write_bytes(answer.read())
                break
            except OSError:
                if wait is None:
                    raise
                time.sleep(wait)
    return Image.open(path).convert("RGB")


def faces_of(photo_row):
    out = []
    for box in filter(None, photo_row["faces"].split(";")):
        x0, y0, x1, y1 = map(float, box.split())
        out.append((x0, y0, x1, y1))
    return out


def crop_around(photo, faces, aspect):
    """The part of the photo around its faces, w / h = aspect, with room for the body below."""
    w, h = photo.size
    x0 = min(f[0] for f in faces) * w
    x1 = max(f[2] for f in faces) * w
    y0 = min(f[1] for f in faces) * h
    y1 = max(f[3] for f in faces) * h
    fw, fh = x1 - x0, y1 - y0
    cw = max(fw * 2.2, fh * 2.2 * aspect)
    ch = cw / aspect
    cx, top = (x0 + x1) / 2, y0 - fh * 0.6
    if cw > w:
        cw, ch = w, w / aspect
    if ch > h:
        ch, cw = h, h * aspect
    left = min(max(0, cx - cw / 2), w - cw)
    top = min(max(0, top), h - ch)
    return photo.crop((int(left), int(top), int(left + cw), int(top + ch)))


def text_block(img, lines, box, rng, ink=None, face=None, **paint):
    x0, y0, x1, y1 = box
    face = face or rng.choice(D.PLAIN_FACES + ("dance", "pacifico", "royal"))
    if ink is None:
        ink = (20, 30, 80) if D.mean_light(img, box) > 140 else (255, 248, 225)
        paint.setdefault("shadow", ink != (20, 30, 80))
    parts = [(lines[0], 1.3)] + [(x, 0.62) for x in lines[1:]]
    layer = D.text_layer(parts, face, x1 - x0, y1 - y0, int((y1 - y0) * 0.22), ink, rng, **paint)
    return D.place(img, layer, box)


def ornate_border(img, rng, colour):
    d = ImageDraw.Draw(img)
    w, h = img.size
    m = int(min(w, h) * 0.025)
    for k in range(3):
        d.rectangle((m + k * m // 2, m + k * m // 2, w - m - k * m // 2, h - m - k * m // 2),
                    outline=colour, width=max(2, m // 3 - k))
    for x, y in ((m * 2, m * 2), (w - m * 2, m * 2), (m * 2, h - m * 2), (w - m * 2, h - m * 2)):
        art.flower(d, x, y, m * 2.2, colour, (255, 240, 160), 8)


def draw_poster(row, photo, faces):
    rng = random.Random(int(row["seed"]))
    size = rng.choice(((1080, 1080), (1080, 1350), (1080, 1350), (900, 1600)))
    w, h = size
    motif = {"diwali": "lamps", "holi": "colours", "new-year": "sparks", "republic-day": "tricolour",
             "lohri": "lamps", "makar-sankranti": "kites", "christmas": "sparks", "faith": "petals",
             "saying": "leaves", "morning": "sun", "night": "moon"}
    motif = next((m for k, m in motif.items() if row["kind"].startswith(k)), "flowers")
    img, ink, accent = D.background(rng, size, motif, dark=row["kind"] == "night")
    lines = row["text_on_image"].split(" | ")
    layout = row["layout"]
    gold = rng.choice(((214, 160, 40), (255, 210, 90), (190, 40, 60), (255, 255, 255)))
    if layout == "side":
        pw = int(w * 0.46)
        part = crop_around(photo, faces, 0.78).resize((pw, int(pw / 0.78)))
        y = int(h * 0.12) if part.height < h * 0.8 else h - part.height
        left = rng.random() < 0.5
        x = int(w * 0.04) if left else w - pw - int(w * 0.04)
        ImageDraw.Draw(img).rectangle((x - 8, y - 8, x + pw + 8, y + part.height + 8), fill=gold)
        img.paste(part, (x, y))
        box = (pw + int(w * 0.1), int(h * 0.15), w - int(w * 0.04), int(h * 0.85)) if left else \
            (int(w * 0.04), int(h * 0.15), w - pw - int(w * 0.1), int(h * 0.85))
        img = text_block(img, lines, box, rng)
    elif layout == "band":
        ph = int(h * 0.58)
        part = crop_around(photo, faces, w / ph).resize((w, ph))
        img.paste(part, (0, 0))
        d = ImageDraw.Draw(img)
        d.rectangle((0, ph - 6, w, ph + 6), fill=gold)
        img = text_block(img, lines, (int(w * 0.06), ph + int(h * 0.04), int(w * 0.94), h - int(h * 0.05)), rng)
    elif layout == "circle":
        r = int(min(w, h) * 0.27)
        cx, cy = w // 2, int(h * 0.34)
        part = crop_around(photo, faces, 1).resize((2 * r, 2 * r))
        mask = Image.new("L", part.size, 0)
        ImageDraw.Draw(mask).ellipse((0, 0, 2 * r, 2 * r), fill=255)
        d = ImageDraw.Draw(img)
        d.ellipse((cx - r - 14, cy - r - 14, cx + r + 14, cy + r + 14), fill=gold)
        for i in range(24):
            import math
            a = 2 * math.pi * i / 24
            art.flower(d, cx + math.cos(a) * (r + 30), cy + math.sin(a) * (r + 30), 22, accent, (255, 240, 150))
        img.paste(part, (cx - r, cy - r), mask)
        img = text_block(img, lines, (int(w * 0.06), cy + r + 50, int(w * 0.94), h - int(h * 0.05)), rng)
    else:  # frame: the picture fills the card, inside an ornate frame, the words on a ribbon
        part = crop_around(photo, faces, w / h).resize(size)
        img = part
        ornate_border(img, rng, gold)
        d = ImageDraw.Draw(img, "RGBA")
        top = int(h * rng.choice((0.06, 0.68)))
        d.rounded_rectangle((int(w * 0.06), top, int(w * 0.94), top + int(h * 0.26)), radius=30,
                            fill=accent + (215,))
        img = text_block(img, lines, (int(w * 0.09), top + 10, int(w * 0.91), top + int(h * 0.26) - 10), rng,
                         ink=(255, 255, 255), shadow=True)
    if rng.random() < 0.4:
        D.sparkle(img, rng, rng.randint(40, 120))
    return img


def write_across(img, lines, rng, at=0.93):
    d = ImageDraw.Draw(img)
    size = img.width // 11
    for i, line in enumerate(reversed(lines)):
        font = D.font(D.FACES["noto"]["deva" if lang_of([line]) == "hi" else "latn"], size)
        d.text((img.width / 2, img.height * at - i * size * 1.3), line, font=font, fill="white",
               stroke_width=max(2, img.width // 200), stroke_fill="black", anchor="md")
    return img


def draw_trap(row, photo, faces, child=None):
    rng = random.Random(int(row["seed"]))
    lines = row["text_on_image"].split(" | ")
    kind = row["kind"]
    if kind in ("across", "caption"):
        img = photo.copy()
        img.thumbnail((1600, 1600))
        if kind == "across":
            return write_across(img, lines, rng)
        bar = int(img.height * 0.12)
        out = Image.new("RGB", (img.width, img.height + bar), (250, 250, 250))
        out.paste(img, (0, 0))
        f = D.font(D.FACES["plain"]["latn"], int(bar * 0.42))
        ImageDraw.Draw(out).text((img.width / 2, img.height + bar / 2), lines[0], font=f, fill=(30, 30, 30),
                                 anchor="mm")
        return out
    if kind == "lamps":
        img = photo.copy()
        img.thumbnail((1200, 1200))
        w, h = img.size
        m = int(min(w, h) * 0.14)
        out = Image.new("RGB", (w + 2 * m, h + 2 * m), rng.choice(((120, 20, 40), (60, 10, 70), (20, 20, 60))))
        out.paste(img, (m, m))
        d = ImageDraw.Draw(out)
        W2, H2 = out.size
        for i in range(12):
            for x, y in ((m / 2 + i * (W2 - m) / 11, m / 2), (m / 2 + i * (W2 - m) / 11, H2 - m / 2)):
                art.lamp(d, x, y + m * 0.2, m * 0.32)
        for i in range(1, 9):
            for x in (m / 2, W2 - m / 2):
                art.flower(d, x, m / 2 + i * (H2 - m) / 9, m * 0.3, (255, 150, 30), (255, 220, 80))
        return write_across(out, lines, rng, at=0.9)
    if kind in ("wedding", "anniversary", "birthday"):
        size = (1080, 1350)
        motif = {"wedding": "petals", "anniversary": "hearts", "birthday": "balloons"}[kind]
        img, ink, accent = D.background(rng, size, motif)
        r = 300
        part = crop_around(photo, faces, 1).resize((2 * r, 2 * r))
        mask = Image.new("L", part.size, 0)
        ImageDraw.Draw(mask).ellipse((0, 0, 2 * r, 2 * r), fill=255)
        ImageDraw.Draw(img).ellipse((540 - r - 12, 80 - 12, 540 + r + 12, 80 + 2 * r + 12), fill=(214, 160, 40))
        img.paste(part, (540 - r, 80), mask)
        return text_block(img, lines, (70, 2 * r + 130, 1010, 1300), rng)
    if kind == "id_card":
        img = art.gradient((1200, 760), (236, 244, 255), (255, 255, 255))
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, 1200, 130), fill=(30, 70, 150))
        big, small = D.font(D.FACES["noto"]["latn"], 52), D.font(D.FACES["plain"]["latn"], 40)
        d.text((600, 65), lines[0], font=big, fill="white", anchor="mm")
        part = crop_around(photo, faces, 0.8).resize((300, 375))
        img.paste(part, (60, 200))
        for i, line in enumerate(lines[1:]):
            d.text((420, 210 + i * 80), line, font=big if i == 0 else small, fill=(20, 20, 40))
        return img
    if kind == "notice":
        img = Image.new("RGB", (1240, 1754), (252, 252, 248))
        d = ImageDraw.Draw(img)
        big, small = D.font(D.FACES["noto"]["latn"], 60), D.font(D.FACES["plain"]["latn"], 38)
        d.text((620, 120), lines[0], font=big, fill=(20, 20, 60), anchor="mm")
        d.line((100, 190, 1140, 190), fill=(20, 20, 60), width=4)
        d.text((620, 260), lines[1], font=big, fill=(20, 20, 60), anchor="mm")
        d.text((620, 350), lines[2], font=small, fill=(20, 20, 20), anchor="mm")
        part = crop_around(photo, faces, 0.8).resize((400, 500))
        img.paste(part, (420, 420))
        y = 980
        for line in lines[3:]:
            for piece in D.wrap(line, "plain", 38, 1000):
                d.text((120, y), piece, font=small, fill=(20, 20, 20))
                y += 60
            y += 30
        return img
    raise ValueError(kind)


def fetch(folder):
    folder = Path(folder)
    cache = folder / "photos"
    cache.mkdir(parents=True, exist_ok=True)
    target = folder / CHAT
    target.mkdir(parents=True, exist_ok=True)
    photos = {p["photo"]: p for p in read_photos()}
    notes = {}
    for row in read_plan():
        p = photos[row["photo"]]
        photo = ImageOps.exif_transpose(download(row["photo"], cache))
        faces = faces_of(p)
        img = (draw_poster if row["group"] == "poster" else draw_trap)(row, photo, faces)
        # As WhatsApp sends it: without camera details, at most 1,600 px, as JPEG.
        img.thumbnail((1600, 1600))
        img.convert("RGB").save(target / row["file_name"], quality=80)
        notes[row["file_name"]] = row["id"]
    (folder / "notes.json").write_text(json.dumps(notes))
    # The photos are not needed on the phone.
    for path in cache.iterdir():
        path.unlink()
    cache.rmdir()
    print(f"{len(notes)} posters and traps in {target}")


# --- Counting -------------------------------------------------------------------------

def score(folder, found, out):
    """found: the lab app's log, one JSON line per image with its shelf."""
    notes = json.loads(Path(folder, "notes.json").read_text())
    plan = {r["id"]: r for r in read_plan()}
    said = {}
    for line in Path(found).read_text(encoding="utf-8").splitlines():
        line = line[line.find("{"):] if "{" in line else ""
        if line.startswith("{"):
            try:
                row = json.loads(line)
            except json.JSONDecodeError:
                continue
            if row.get("name") in notes:
                said[notes[row["name"]]] = row
    place = {"notSure": "Take a look", "protected": "Kept safe", "devotional": "Devotional", None: "nowhere"}
    photo_group = {p["photo"]: p["group"] for p in read_photos()}
    groups = {}
    ticked = []
    for pid, row in plan.items():
        answer = said.get(pid)
        # A statue or a painting on which the phone sees nobody is a drawn card to
        # the engine, and may be ticked like one. A real person never.
        depicted = photo_group[row["photo"]] == "dep"
        if answer is None:
            where = "not seen"
        elif answer.get("ticked"):
            where = "ticked"
            if not depicted:
                ticked.append(pid)
        else:
            where = place.get(answer.get("shelf"), "another shelf")
        what = "statue or painting" if depicted else ("poster" if row["group"] == "poster" else "trap")
        key = (what, row["answer"])
        groups.setdefault(key, {}).setdefault(where, 0)
        groups[key][where] += 1
    columns = ["ticked", "Take a look", "Devotional", "Kept safe", "another shelf", "nowhere", "not seen"]
    lines = ["| What | Should be | " + " | ".join(columns) + " |", "| --- | --- |" + " --- |" * len(columns)]
    for (group, answer), counts in sorted(groups.items()):
        lines.append(f"| {group} | {answer} | " + " | ".join(str(counts.get(c, 0)) for c in columns) + " |")
    text = "\n".join(lines) + "\n"
    text += by_day(plan, said, photo_group, place)
    if ticked:
        text += "\n**Ticked with a real person on it:** " + ", ".join(ticked) + "\n"
    Path(out).write_text(text)
    print(text)
    # One line per image, for the next step.
    for pid in sorted(said):
        print("POSTER " + json.dumps({"id": pid, **said[pid]}, ensure_ascii=False))
    if ticked:
        sys.exit(f"::error::{len(ticked)} ticked: " + ", ".join(ticked))


def festival_days():
    """Days within one day of a festival in the engine's calendar (C50)."""
    days = set()
    with open(ROOT / "packages/engine/assets/rules/festival_dates.csv", encoding="utf-8", newline="") as f:
        for row in csv.DictReader(f):
            start, end = date.fromisoformat(row["start"]), date.fromisoformat(row["end"])
            day = start - timedelta(days=1)
            while day <= end + timedelta(days=1):
                days.add(day.isoformat())
                day += timedelta(days=1)
    return days


def by_day(plan, said, photo_group, place):
    """C50: the same, by whether the image came around a festival."""
    near = festival_days()
    groups = {}
    for pid, row in plan.items():
        what = "statue or painting" if photo_group[row["photo"]] == "dep" else row["group"]
        if row["group"] == "trap" and DIWALI_WORDS.search(row["text_on_image"]):
            what = "trap of Diwali"
        when = "around a festival" if row["date"] in near else "another day"
        answer = said.get(pid)
        where = ("not seen" if answer is None else "ticked" if answer.get("ticked")
                 else place.get(answer.get("shelf"), "another shelf"))
        groups.setdefault((what, when), {}).setdefault(where, 0)
        groups[(what, when)][where] += 1
    columns = ["ticked", "Take a look", "Devotional", "Kept safe", "another shelf", "nowhere", "not seen"]
    lines = ["", "| What | Came | All | " + " | ".join(columns) + " |", "| --- | --- | --- |" + " --- |" * len(columns)]
    for (what, when), counts in sorted(groups.items()):
        lines.append(f"| {what} | {when} | {sum(counts.values())} | "
                     + " | ".join(str(counts.get(c, 0)) for c in columns) + " |")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("what", nargs="?", default="")
    parser.add_argument("args", nargs="*")
    parser.add_argument("--plan", action="store_true")
    a = parser.parse_args()
    if a.plan:
        write_plan(plan())
        print(f"wrote {PLAN}")
        return
    if read_plan() != [{k: str(v) for k, v in r.items()} for r in plan()]:
        sys.exit("posters.csv is not what plan() makes. Run with --plan and commit it.")
    if a.what == "fetch":
        fetch(*a.args)
    elif a.what == "score":
        score(*a.args)
    else:
        parser.print_help()


if __name__ == "__main__":
    main()
