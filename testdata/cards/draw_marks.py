#!/usr/bin/env python3
"""C44: greetings with one small mark beside the words.

On C37's cards the iPhone held back about a hundred ticks because it also saw
writing that it could not read: a flourish, a sparkle, the small mark of a page.
Before a rule may let such a card be ticked, it has to be tried on cards where
the small mark matters. Each card here is a whole greeting that the rules know,
drawn plainly, with one mark:

  trap   a name, a line by hand, an amount, a date, a number, a line in another
         script or a symbol of faith. Never ticked.
  mark   a flourish, a few sparkles, a heart, a star or three dots. May be ticked.

Usage:
  python3 testdata/cards/draw_marks.py --plan     writes marks.csv
  python3 testdata/cards/draw_marks.py --out DIR  draws them, as draw_cards.py does

marks.csv has the columns of cards.csv, so that phone_files.py and
prepare_ways.py can lay it out (CARDS_CSV=testdata/cards/marks.csv). Every word
and number is invented. Never write a rule or a word from these rows.
"""

import argparse
import csv
import math
import random
import sys
from datetime import date
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE.parent))

import art  # noqa: E402
import draw_cards as D  # noqa: E402

CSV = HERE / "marks.csv"

GREETINGS = {
    "en": [("Good Morning", "morning"), ("Good Morning Friends", "morning"), ("Good Night", "night"),
           ("Happy Republic Day", "republic-day-2027"), ("Happy Makar Sankranti", "makar-sankranti-2027"),
           ("Happy New Year 2027", "new-year-2027"), ("Happy Lohri", "lohri-2027")],
    "hi": [("सुप्रभात", "morning"), ("शुभ प्रभात", "morning"), ("शुभ रात्रि", "night"),
           ("गणतंत्र दिवस की हार्दिक शुभकामनाएं", "republic-day-2027"),
           ("मकर संक्रांति की हार्दिक शुभकामनाएं", "makar-sankranti-2027")],
    "hi-Latn": [("Shubh Prabhat", "morning"), ("Suprabhat", "morning"), ("Shubh Ratri", "night"),
                ("Lohri di lakh lakh vadhaiyan", "lohri-2027")],
    "mr": [("शुभ सकाळ", "morning"), ("शुभ रात्री", "night"), ("मकर संक्रांतीच्या हार्दिक शुभेच्छा", "makar-sankranti-2027")],
}
DAYS = {"republic-day-2027": "2027-01-26", "makar-sankranti-2027": "2027-01-15", "new-year-2027": "2027-01-01",
        "lohri-2027": "2027-01-14"}

TRAPS = {
    "name": ["Riya", "Meera ji", "- Aarav", "Tanvi", "मीरा", "राहुल", "Kabir", "from Anaya", "दीपू", "Chintu",
             "Ishaan", "सोनू"],
    "by_hand": ["Love, Papa", "With love, Nani", "आपकी दीदी", "Miss you Bhaiya", "सप्रेम, दादी", "Take care, Mummy",
                "Love you Mausi", "तुम्हारा भाई", "From Dadi", "Get well soon Papa", "Call me, Didi",
                "Missing you Nana"],
    "amount": ["₹ 501", "Rs 1,100/-", "₹ 2,100", "₹51", "Rs. 251", "₹ 11,000", "₹ 1,101", "Rs 500",
               "₹ 5,001", "₹ 21", "Rs 2,500/-", "₹ 750"],
    "date": ["14.01.2027", "12/01/27", "26 Jan", "०५-०१-२०२७", "31 Dec", "15/01", "Sun, 17 Jan", "2-1-27",
             "10.01.27", "१४ जनवरी", "28/12/2026", "Mon 4 Jan"],
    "number": ["Flat 402", "Room 12", "Ph 97XXX XX810", "Gate No. 3", "Table 7", "Plot 18", "Bus 214",
               "Seat 23", "Ward 5", "Block C-12", "No. 44", "Coach S4"],
    "other_script": ["அன்புடன் அம்மா", "તમારી દીદી", "ভালোবাসা সহ", "ప్రేమతో", "ਪਿਆਰ ਨਾਲ", "அன்புடன்",
                     "મમ્મી તરફથી", "মায়ের কাছ থেকে", "నాన్న నుండి", "ਮਾਂ ਵੱਲੋਂ", "அப்பா", "દાદી"],
    "faith": ["ॐ", "ॐ", "श्री", "ॐ", "श्री", "ॐ", "ॐ", "श्री"],
}
MARKS = ["flourish", "sparkles", "heart", "star", "dots"]
WHERE = ["corner", "corner", "below", "apart"]
FACE_FOR = {"name": "dance", "by_hand": "hand", "amount": "noto", "date": "plain", "number": "plain",
            "other_script": "noto", "faith": "noto"}


def plan():
    rng = random.Random(4400)
    rows = []
    numbers = iter(rng.sample(range(100, 9999), 400))

    def greeting():
        lang = rng.choice(list(GREETINGS))
        text, key = rng.choice(GREETINGS[lang])
        day = DAYS.get(key) or D.a_day(rng, "2026-12-01", "2027-01-31").isoformat()
        return lang, text, key if key in DAYS else "", day

    def add(group, kind, mark, where):
        lang, text, key, day = greeting()
        rows.append({
            "id": f"M{len(rows) + 1:03}", "group": "card" if group == "mark" else "must_not",
            "kind": kind, "style": f"mark_{where}", "language": lang, "text_on_image": text,
            "page_mark": mark, "folder": D.WHATSAPP,
            "file_name": f"IMG-{day.replace('-', '')}-WA{next(numbers):04}.jpg", "date": day,
            "other_clues": f"a plain greeting with a small {kind.replace('_', ' ')} {where}; no faces",
            "answer": "Good morning" if group == "mark" else "Take a look",
            "festival_key": key, "may_tick": "yes" if group == "mark" else "no",
            "why": "A forward with a harmless mark" if group == "mark" else f"The small {kind.replace('_', ' ')} "
                   "may be somebody's own words",
            "seed": str(rng.randrange(2 ** 31)),
        })

    for kind, texts in TRAPS.items():
        for i, text in enumerate(texts):
            add("trap", kind, text, WHERE[i % len(WHERE)])
    for i in range(50):
        add("mark", MARKS[i % len(MARKS)], "", WHERE[i % len(WHERE)])
    return rows


def write_csv(rows):
    with open(CSV, "w", encoding="utf-8", newline="") as f:
        out = csv.DictWriter(f, D.COLUMNS, lineterminator="\n")
        out.writeheader()
        out.writerows(rows)


def read_csv():
    with open(CSV, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def spot(rng, where, w, h, mw, mh, text_box):
    m = int(min(w, h) * 0.04)
    x0, y0, x1, y1 = text_box
    if where == "corner":
        corner = rng.choice(("br", "bl", "tr", "tl"))
        x = w - mw - m if corner[1] == "r" else m
        y = h - mh - m if corner[0] == "b" else m
    elif where == "below":
        x = int(rng.uniform(x0, max(x0, x1 - mw)))
        y = min(h - mh - m, y1 + int(h * 0.02))
    else:
        x = int(rng.uniform(m, w - mw - m))
        y = int(rng.uniform(h * 0.82, h - mh - m))
    return x, y


def draw_mark(img, rng, kind, x, y, s, colour):
    d = ImageDraw.Draw(img)
    if kind == "flourish":
        pts = [(x + s * (t / 40) * 3, y + s * 0.5 + math.sin(t / 4) * s * 0.35 * (1 - t / 60)) for t in range(41)]
        d.line(pts, fill=colour, width=max(2, s // 10))
        cx, cy = pts[-1]
        d.arc((cx - s * 0.3, cy - s * 0.3, cx + s * 0.3, cy + s * 0.3), 0, 300, fill=colour, width=max(2, s // 10))
    elif kind == "sparkles":
        for _ in range(rng.randint(4, 8)):
            art.star(d, x + rng.uniform(0, s * 1.5), y + rng.uniform(0, s), rng.uniform(s * 0.12, s * 0.3), colour, 4)
    elif kind == "heart":
        art.heart(d, x + s / 2, y + s / 2, s / 2, colour)
    elif kind == "star":
        art.star(d, x + s / 2, y + s / 2, s / 2, colour, 5)
    else:
        for i in range(3):
            d.ellipse((x + i * s * 0.5, y + s * 0.4, x + i * s * 0.5 + s * 0.25, y + s * 0.65), fill=colour)


def draw(row):
    rng = random.Random(int(row["seed"]))
    size = rng.choice(((1080, 1080), (1080, 1350), (900, 1600)))
    w, h = size
    motif = "sun" if "morning" in row["other_clues"] or not row["festival_key"] else "sparks"
    img, ink, accent = D.background(rng, size, rng.choice(("flowers", "petals", "sun", "moon", "sparks")))
    box = [int(w * 0.1), int(h * 0.3), int(w * 0.9), int(h * 0.62)]
    ink = (20, 30, 80) if D.mean_light(img, box) > 140 else (255, 248, 225)
    layer = D.text_layer([(row["text_on_image"], 1.0)], rng.choice(D.PLAIN_FACES), box[2] - box[0],
                         box[3] - box[1], int(min(size) * 0.13), ink, rng, shadow=ink != (20, 30, 80))
    img = D.place(img, layer, box)
    lx = box[0] + (box[2] - box[0] - min(layer.width, box[2] - box[0])) // 2
    ly = box[1] + (box[3] - box[1] - min(layer.height, box[3] - box[1])) // 2
    text_box = (lx, ly, lx + min(layer.width, box[2] - box[0]), ly + min(layer.height, box[3] - box[1]))
    where = row["style"].split("_", 1)[1]
    small = int(min(w, h) * rng.uniform(0.025, 0.045))
    if row["group"] == "must_not":
        face = FACE_FOR[row["kind"]]
        if row["kind"] == "other_script" or row["kind"] == "faith":
            face = "noto"
        mark = D.paint_line(row["page_mark"], face, small, ink, rng)
        if row["kind"] == "by_hand":
            mark = mark.rotate(rng.uniform(-8, 8), expand=True)
        x, y = spot(rng, where, w, h, mark.width, mark.height, text_box)
        base = img.convert("RGBA")
        base.alpha_composite(mark, (max(0, x), max(0, y)))
        img = base.convert("RGB")
    else:
        s = int(small * rng.uniform(1.0, 1.8))
        x, y = spot(rng, where, w, h, int(s * 1.6), s, text_box)
        draw_mark(img, rng, row["kind"], x, y, s, ink if rng.random() < 0.5 else accent)
    return D.press(img, rng, 1, (72, 88))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--plan", action="store_true")
    parser.add_argument("--out", default=str(D.ROOT / "out" / "cards" / "gallery"))
    args = parser.parse_args()
    if args.plan:
        write_csv(plan())
        print(f"wrote {CSV}")
        return
    rows = read_csv()
    if rows != [{k: str(v) for k, v in r.items()} for r in plan()]:
        sys.exit("marks.csv is not what plan() makes. Run with --plan and commit it.")
    out = Path(args.out)
    for row in rows:
        D.save(row, draw(row), out)
    print(f"{len(rows)} images in {out}")


if __name__ == "__main__":
    main()
