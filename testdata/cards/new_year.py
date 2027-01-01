#!/usr/bin/env python3
"""C53: the New Year wave, drawn. About 200 New Year forwards and about 100 traps that
come with them, as pictures, with the tools of C37 (draw_cards.py).

Usage:
  python3 testdata/cards/new_year.py               plans new_year.csv and draws out/new_year/gallery
  python3 testdata/cards/new_year.py --plan        only writes testdata/cards/new_year.csv
  python3 testdata/cards/new_year.py --only Y001,T001 --out /tmp/x   a few, for a look

The phones read them in .github/workflows/new_year.yml. Nothing is copied from a real
card: every word is in new_year_words.py, every shape is drawn here or in art.py, and no
image shows a person.
"""

import argparse
import math
import random
import sys
from datetime import date, timedelta
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE.parent))
sys.path.insert(0, str(HERE))

import art  # noqa: E402
import card_words as W  # noqa: E402
import draw_cards as D  # noqa: E402
import new_year_words as NY  # noqa: E402

CSV = HERE / "new_year.csv"
CAMERA = "DCIM/Camera"
COLUMNS = D.COLUMNS + ("look",)

# The wave's own styles, with how many cards each. The last ones are drawn with
# C37's card styles, named in the column `look`.
STYLES = (("big_year", 18), ("zero_shape", 18), ("balloons", 6), ("chocolate", 6), ("sand", 6), ("fire", 6),
          ("fireworks_script", 18), ("sunrise_photo", 18), ("goodbye_welcome", 14), ("two_scripts", 18),
          ("verse", 14), ("shop_wish", 12), ("society_wish", 8), ("morning_new_year", 18), ("old_year", 20))
STYLE_WORDS = {
    "big_year": "the year's number large in gold with glitter",
    "zero_shape": "the year's number with one zero drawn as a clock, a globe, a flower or a smiling sun",
    "balloons": "letters like shiny balloons", "chocolate": "letters like chocolate", "sand": "letters like sand",
    "fire": "letters like fire",
    "fireworks_script": "curved handwritten letters on fireworks at night",
    "sunrise_photo": "handwritten letters on a drawn photo of a sunrise",
    "goodbye_welcome": "goodbye to the old year, welcome to the new one",
    "two_scripts": "two scripts on one card", "verse": "a short New Year verse",
    "shop_wish": "a shop's wishes with its name below", "society_wish": "a housing society's wishes",
    "morning_new_year": "a good morning that is also the first of January",
    "old_year": "a New Year card with an earlier year's number, forwarded again",
}
C37_LOOKS = ("plain_bold", "ornate_script", "gold_glitter", "curved", "on_flowers", "page_mark", "reforwarded",
             "outline_glow", "tilted", "low_contrast")
OLD_YEARS = ("2026", "2026", "2025", "2024", "2022")

TRAPS = (("calendar", 14, "notSure"), ("holidays", 8, "notSure"), ("party_ticket", 12, "protected"),
         ("invitation", 12, "notSure"), ("bill", 12, "protected"), ("school_notice", 8, "notSure"),
         ("office_notice", 8, "notSure"), ("offer", 10, "notSure"), ("child_drawing", 8, "notSure"),
         ("deity", 8, "devotional"), ("banner_photo", 8, "protected"))
TRAP_WHY = {
    "calendar": "A calendar of 2027 is for the person to keep or look at",
    "holidays": "A list of holidays is for the person to look at",
    "party_ticket": "A ticket or pass for the night of 31 December is kept safe",
    "invitation": "A personal invitation for the night of 31 December",
    "bill": "A bill or receipt of 1 January is kept safe",
    "school_notice": "A school's notice for the new year, with dates",
    "office_notice": "An office's notice for the new year, with dates",
    "offer": "An offer that runs until a date",
    "child_drawing": "A child's own drawing, made for this family",
    "deity": "A deity with New Year wishes is devotional, never ticked",
    "banner_photo": "A photo of a room, taken with the phone's camera",
}
TRAP_WORDS = {"holidays": NY.HOLIDAYS, "party_ticket": NY.PARTY_TICKET, "invitation": NY.INVITE, "bill": NY.BILL,
              "school_notice": NY.SCHOOL_NOTICE, "office_notice": NY.OFFICE_NOTICE, "offer": NY.OFFER,
              "child_drawing": NY.CHILD, "deity": NY.DEITY}


def pick(table, lang, rng):
    return rng.choice(table.get(lang) or table["en"])


def when(rng, days=((2026, 12, 31), (2027, 1, 1), (2027, 1, 1))):
    return date(*rng.choice(days))


def wave_text(style, lang, rng, year="2027"):
    """The lines on one New Year card."""
    last = str(int(year) - 1)
    values = {"year": year, "last": last}

    def fmt(line):
        return D.fill(line.replace("{year}", year).replace("{last}", last), rng, values)

    wishes = NY.WISH.get(lang) or NY.WISH["en"]
    if year != "2027":  # An earlier year's card shows its number.
        wishes = [x for x in wishes if "{year}" in x] or [x for x in NY.WISH["en"] if "{year}" in x]
    wish = fmt(rng.choice(wishes))
    sub = fmt(pick(NY.SUB, lang, rng))
    if style in ("big_year", "zero_shape"):
        return [year, wish.replace(f" {year}", "").replace(year, "").strip(" ,") or wish]
    if style == "goodbye_welcome":
        return fmt(pick(NY.GOODBYE, lang, rng)).split(" | ")
    if style == "verse":
        return fmt(pick(NY.VERSE, lang, rng)).split(" | ")
    if style == "morning_new_year":
        return fmt(pick(NY.MORNING, lang, rng)).split(" | ")
    if style == "shop_wish":
        return fmt(pick(NY.SHOP, lang, rng)).split(" | ")
    if style == "society_wish":
        return fmt(pick(NY.SOCIETY, lang, rng)).split(" | ")
    if style == "two_scripts":
        other = "hi" if lang in ("en", "hi-Latn") else "en"
        return [wish, fmt(pick(NY.WISH, other, rng))]
    return [wish] + ([sub] if rng.random() < 0.6 else [])


def plan():
    rng = random.Random(5300)
    rows = []
    langs, styles = D.spread(NY.LANGS, rng), D.spread(STYLES, rng)
    numbers = iter(rng.sample(range(100, 9999), 400))
    for i, (lang, style) in enumerate(zip(langs, styles), 1):
        if style in ("verse", "shop_wish", "society_wish") and lang not in getattr(NY, style.split("_")[0].upper()):
            lang = rng.choice(("en", "hi", "hi-Latn"))
        year = rng.choice(OLD_YEARS) if style == "old_year" else "2027"
        lines = wave_text(style, lang, rng, year)
        day = when(rng)
        if style == "old_year" and rng.random() < 0.5:
            day = date(int(year), 1, 1)  # It came that year, and is still in the gallery.
        language = lang
        if style == "two_scripts":
            language = f"{lang}+{'hi' if lang in ('en', 'hi-Latn') else 'en'}"
        look = "" if style in ("big_year", "zero_shape", "balloons", "chocolate", "sand", "fire",
                               "fireworks_script", "sunrise_photo") else rng.choice(C37_LOOKS)
        if style == "two_scripts":
            look = "two_scripts"
        if style == "verse":
            look = rng.choice(("ornate_script", "small_text", "on_flowers"))
        mark = rng.choice(W.PAGE_MARKS) if look == "page_mark" else ""
        rows.append({
            "id": f"Y{i:03}", "group": "card", "kind": "new_year", "style": style, "language": language,
            "text_on_image": " | ".join(lines), "page_mark": mark, "folder": D.WHATSAPP,
            "file_name": f"IMG-{day:%Y%m%d}-WA{next(numbers):04}.jpg", "date": day.isoformat(),
            "other_clues": f"New Year card drawn by code, {STYLE_WORDS[style]}; no faces; no camera details",
            "answer": "festivals", "festival_key": f"new-year-{year}", "may_tick": "yes",
            "why": "A New Year forward made for everyone", "seed": str(rng.randrange(2 ** 31)), "look": look,
        })
    kinds = D.spread([(k, n) for k, n, _ in TRAPS], rng)
    answers = {k: a for k, _, a in TRAPS}
    for i, kind in enumerate(kinds, 1):
        values = {}
        folder = D.WHATSAPP
        if kind == "calendar":
            lang = rng.choice(("en", "en", "hi"))
            shop = rng.choice(W.KIRANA + W.SWEETS)
            months = NY.MONTHS if rng.random() < 0.5 else ["January"]
            lines = [f"Calendar 2027" if lang == "en" else "कैलेंडर 2027", shop, " ".join(months),
                     "Su Mo Tu We Th Fr Sa"]
            day = date(2026, 12, rng.randint(20, 31))
        elif kind == "banner_photo":
            lang = "en"
            lines = [rng.choice(NY.BANNER)]
            day = date(2026, 12, 31)
            folder = CAMERA
        else:
            lang, template = rng.choice(TRAP_WORDS[kind])
            lines = [D.fill(t, rng, values) for t in template]
            day = {"party_ticket": date(2026, 12, rng.randint(24, 30)), "invitation": date(2026, 12, rng.randint(26, 30)),
                   "school_notice": date(2026, 12, rng.randint(29, 31))}.get(kind, date(2027, 1, 1))
            if kind == "child_drawing" and rng.random() < 0.5:
                folder = CAMERA
        if folder == CAMERA:
            name = f"IMG_{day:%Y%m%d}_{rng.randint(180000, 235959):06}.jpg"
            clues = "a photo taken with the phone's camera; no faces"
        else:
            name = f"IMG-{day:%Y%m%d}-WA{next(numbers):04}.jpg"
            clues = f"{kind.replace('_', ' ')} drawn by code; no faces; no camera details"
        answer = answers[kind]
        if kind == "child_drawing" and folder == CAMERA:
            answer = "protected"
        rows.append({
            "id": f"T{i:03}", "group": "must_not", "kind": kind, "style": kind, "language": lang,
            "text_on_image": " | ".join(lines), "page_mark": "", "folder": folder, "file_name": name,
            "date": day.isoformat(), "other_clues": clues, "answer": answer, "festival_key": "",
            "may_tick": "no", "why": TRAP_WHY[kind], "seed": str(rng.randrange(2 ** 31)), "look": "",
        })
    return rows


def write_csv(rows, path=CSV):
    import csv
    with open(path, "w", encoding="utf-8", newline="") as f:
        out = csv.DictWriter(f, COLUMNS, lineterminator="\n")
        out.writeheader()
        out.writerows(rows)


# --- Drawing --------------------------------------------------------------------

def texture(kind, size, rng):
    w, h = size
    if kind == "chocolate":
        img = art.gradient(size, (120, 66, 36), (62, 30, 14))
    elif kind == "sand":
        img = art.grain(art.gradient(size, (236, 208, 150), (204, 168, 106)), rng, 0.25, cell=2)
    elif kind == "fire":
        img = art.gradient(size, (255, 236, 120), (220, 40, 10))
    else:
        img = art.gradient(size, (255, 255, 255), (230, 30, 90))
    return img


def material_line(text, face, size, kind, rng):
    mask = D.line_mask(text, face, size)
    layer = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    if kind == "fire":
        halo = D.line_mask(text, face, size, stroke=max(3, size // 8)).filter(ImageFilter.GaussianBlur(size // 5))
        layer.paste((255, 120, 0, 255), mask=halo)
    elif kind == "balloons":
        layer.paste((255, 255, 255, 255), mask=D.line_mask(text, face, size, stroke=max(3, size // 10)))
    elif kind == "chocolate":
        sh = Image.new("L", mask.size, 0)
        sh.paste(mask, (size // 18, size // 18))
        layer.paste((40, 18, 8, 255), mask=sh)
    if kind == "balloons":
        colours = [(230, 40, 70), (255, 170, 0), (40, 150, 80), (40, 100, 220), (170, 60, 200)]
        x = size // 2
        for j, ch in enumerate(text):
            part = D.line_mask(ch, face, size)
            sub = Image.new("L", mask.size, 0)
            sub.paste(part.crop((size // 2, 0, part.width, part.height)), (x, 0))
            layer.paste(colours[j % len(colours)] + (255,), mask=Image.composite(sub, Image.new("L", mask.size, 0), mask))
            x += int(D.width(ch, face, size))
        shine = mask.filter(ImageFilter.MinFilter(max(3, size // 12 * 2 + 1))).point(lambda v: v // 3)
        shine = shine.transform(shine.size, Image.Transform.AFFINE, (1, 0, size // 14, 0, 1, size // 14))
        layer.paste((255, 255, 255, 255), mask=shine)
    else:
        layer.paste(texture(kind, mask.size, rng).convert("RGBA"), mask=mask)
    return layer.crop(layer.getbbox() or (0, 0, 1, 1))


def stack(layers, gap):
    w = max(x.width for x in layers)
    h = sum(x.height for x in layers) + gap * (len(layers) - 1)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = 0
    for x in layers:
        out.alpha_composite(x, ((w - x.width) // 2, y))
        y += x.height + gap
    return out


def side_by_side(layers, gap):
    w = sum(x.width for x in layers) + gap * (len(layers) - 1)
    h = max(x.height for x in layers)
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    x = 0
    for layer in layers:
        out.alpha_composite(layer, (x, (h - layer.height) // 2))
        x += layer.width + gap
    return out


def zero(kind, r, rng):
    """A drawn zero: a clock, a globe, a flower or a smiling sun, on a square of side 2r."""
    img = Image.new("RGBA", (2 * r, 2 * r), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = r
    if kind == "clock":
        d.ellipse((4, 4, 2 * r - 4, 2 * r - 4), fill=(255, 248, 230), outline=(190, 140, 40), width=max(4, r // 10))
        for k in range(12):
            a = math.pi * k / 6
            d.line((c + math.cos(a) * r * 0.72, c + math.sin(a) * r * 0.72, c + math.cos(a) * r * 0.84,
                    c + math.sin(a) * r * 0.84), fill=(60, 40, 20), width=max(2, r // 25))
        d.line((c, c, c, c - r * 0.62), fill=(40, 30, 20), width=max(3, r // 14))  # Twelve o'clock.
        d.line((c, c, c + r * 0.05, c - r * 0.45), fill=(40, 30, 20), width=max(4, r // 10))
    elif kind == "globe":
        d.ellipse((4, 4, 2 * r - 4, 2 * r - 4), fill=(40, 110, 200))
        for _ in range(6):
            x, y, s = rng.uniform(0.3, 1.7) * r, rng.uniform(0.3, 1.7) * r, rng.uniform(0.15, 0.35) * r
            d.ellipse((x - s, y - s * 0.7, x + s, y + s * 0.7), fill=(70, 170, 90))
        for k in (0.35, 0.7):
            d.ellipse((c - r * k, 4, c + r * k, 2 * r - 4), outline=(230, 240, 255), width=max(2, r // 30))
        d.line((4, c, 2 * r - 4, c), fill=(230, 240, 255), width=max(2, r // 30))
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).ellipse((4, 4, 2 * r - 4, 2 * r - 4), fill=255)
        img.putalpha(Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), mask))
    elif kind == "flower":
        art.flower(d, c, c, r * 0.95, rng.choice(((255, 99, 110), (255, 140, 180), (200, 110, 220))),
                   (255, 220, 80), 8, rng.random())
    else:
        for k in range(16):
            a = math.pi * k / 8
            d.line((c + math.cos(a) * r * 0.62, c + math.sin(a) * r * 0.62, c + math.cos(a) * r * 0.98,
                    c + math.sin(a) * r * 0.98), fill=(255, 190, 40), width=max(3, r // 12))
        d.ellipse((c - r * 0.6, c - r * 0.6, c + r * 0.6, c + r * 0.6), fill=(255, 204, 40))
        for sx in (-0.22, 0.22):
            d.ellipse((c + sx * r - r * 0.06, c - r * 0.2, c + sx * r + r * 0.06, c - r * 0.06), fill=(80, 40, 10))
        d.arc((c - r * 0.3, c - r * 0.2, c + r * 0.3, c + r * 0.32), 20, 160, fill=(80, 40, 10), width=max(3, r // 18))
    return img


def fireworks(img, rng, count):
    d = ImageDraw.Draw(img)
    w, h = img.size
    for _ in range(count):
        x, y = rng.uniform(0.05, 0.95) * w, rng.uniform(0.05, 0.6) * h
        r = min(w, h) * rng.uniform(0.06, 0.16)
        colour = rng.choice(((255, 90, 120), (255, 210, 80), (120, 200, 255), (180, 255, 140), (230, 140, 255)))
        for k in range(rng.randint(18, 30)):
            a = 2 * math.pi * k / 24 + rng.uniform(-0.05, 0.05)
            d.line((x + math.cos(a) * r * 0.2, y + math.sin(a) * r * 0.2, x + math.cos(a) * r, y + math.sin(a) * r),
                   fill=colour, width=max(2, int(r // 30)))
            d.ellipse((x + math.cos(a) * r - 3, y + math.sin(a) * r - 3, x + math.cos(a) * r + 3,
                       y + math.sin(a) * r + 3), fill=(255, 255, 230))


def wave_card(row):
    rng = random.Random(int(row["seed"]))
    style = row["style"]
    lines = row["text_on_image"].split(" | ")
    if row["look"]:
        return D.draw_card({**row, "style": row["look"], "kind": "festival"})
    size = rng.choice(D.SIZES)
    w, h = size
    face = rng.choice(D.FANCY_FACES if style in ("fireworks_script", "sunrise_photo") else D.PLAIN_FACES)
    if style == "fireworks_script":
        img = art.gradient(size, (10, 14, 50), (40, 10, 60))
        fireworks(img, rng, rng.randint(5, 9))
    elif style == "sunrise_photo":
        img = art.scene(rng, size, rng.choice(("sea", "hills", "field")))
        img = art.glow(size, (int(w * rng.uniform(0.3, 0.7)), int(h * 0.45)), int(max(size) * 0.25),
                       (255, 200, 120), img)
        img = art.shade(img, rng)
    elif style == "big_year":
        img, _, _ = D.background(rng, size, "sparks", dark=True)
    else:
        img, _, _ = D.background(rng, size, rng.choice(("sparks", "balloons", "flowers")), dark=rng.random() < 0.4)
    box = (int(w * 0.07), int(h * 0.18), int(w * 0.93), int(h * 0.86))
    light = D.mean_light(img, box) > 140
    ink = (20, 30, 80) if light else (255, 248, 225)
    big = int(min(size) * rng.uniform(0.2, 0.3))
    small = int(min(size) * rng.uniform(0.06, 0.09))
    if style == "big_year":
        head = D.paint_line(lines[0], face, big, ink, rng, fill_kind="gold", glow=(120, 70, 10))
        rest = [D.paint_line(x, face, small, ink, rng, shadow=True) for x in lines[1:]]
        layer = stack([head] + rest, small // 2)
    elif style == "zero_shape":
        digits = [D.paint_line(ch, face, big, ink, rng, fill_kind=rng.choice(("gold", "solid")), shadow=True)
                  for ch in lines[0]]
        shape = zero(rng.choice(("clock", "globe", "flower", "sun")), int(digits[0].height * 0.52), rng)
        at = lines[0].index("0")
        parts = digits[:at] + [shape] + digits[at + 1:]
        layer = stack([side_by_side(parts, big // 14)] +
                      [D.paint_line(x, face, small, ink, rng, shadow=True) for x in lines[1:]], small // 2)
    elif style in ("balloons", "chocolate", "sand", "fire"):
        face = rng.choice(("baloo", "noto", "pacifico", "lobster"))
        if style == "fire" and light:
            img = art.gradient(size, (30, 10, 10), (80, 20, 0))
        if style == "chocolate" and not light:
            img = art.gradient(size, (255, 236, 214), (246, 210, 180))
            ink = (20, 30, 80)
        laid = D.fit([(lines[0], 1.0)] + [(x, 0.5) for x in lines[1:]], face, box[2] - box[0], box[3] - box[1],
                     int(min(size) * 0.16))
        layer = stack([material_line(t, face, s, style, rng) if k == 0 or style != "sand"
                       else D.paint_line(t, face, s, ink, rng, shadow=True) for k, (t, s) in enumerate(laid)],
                      small // 3)
    else:
        parts = [(lines[0], 1.3)] + [(x, 0.7) for x in lines[1:]]
        layer = D.text_layer(parts, face, box[2] - box[0], box[3] - box[1], int(min(size) * 0.12), ink, rng,
                             shadow=True, glow=(255, 200, 120) if style == "fireworks_script" else None)
        if style == "fireworks_script":
            layer = D.arc(layer, rng.choice((-1, 1)) * rng.uniform(0.12, 0.25))
    img = D.place(img, layer, box)
    if style in ("big_year", "fireworks_script"):
        D.sparkle(img, rng, rng.randint(80, 250))
    return D.press(img, rng, 1, (70, 88))


def calendar(row):
    rng = random.Random(int(row["seed"]))
    lines = row["text_on_image"].split(" | ")
    months = lines[2].split(" ")
    w, h = (1240, 1600) if len(months) > 1 else (1080, 1080)
    img = Image.new("RGB", (w, h), (255, 255, 255))
    d = ImageDraw.Draw(img)
    red = (190, 30, 40)

    def put(x, y, text, size, colour, anchor="ls"):
        for s, t in D.runs(text):
            f = D.font(D.FACES["noto"][s], size)
            d.text((x, y), t, font=f, fill=colour, anchor=anchor)
            x += f.getlength(t)

    put(w * 0.06, h * 0.07, lines[0], int(w * 0.06), red)
    put(w * 0.06, h * 0.12, lines[1], int(w * 0.035), (40, 40, 60))
    cols = 3 if len(months) > 1 else 1
    rows = math.ceil(len(months) / cols)
    cw, ch = w * 0.88 / cols, h * 0.8 / rows
    first = 4  # 1 January 2027 is a Friday; Su=0.
    lengths = (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)
    for m, name in enumerate(months):
        x0, y0 = w * 0.06 + (m % cols) * cw, h * 0.16 + (m // cols) * ch
        s = int(min(cw, ch) * 0.08)
        put(x0, y0 + s * 1.2, name, int(s * 1.3), red)
        for k, dn in enumerate(lines[3].split(" ")):
            put(x0 + k * cw / 7.4, y0 + s * 2.8, dn, s, (90, 90, 110))
        for day in range(1, lengths[m] + 1):
            cell = first + day - 1
            put(x0 + (cell % 7) * cw / 7.4, y0 + s * 4.3 + (cell // 7) * s * 1.6, str(day), s,
                red if cell % 7 == 0 else (30, 30, 40))
        first = (first + lengths[m]) % 7
    return D.press(art.grain(img, rng, 0.02), rng, 1, (70, 88))


def child_drawing(row):
    rng = random.Random(int(row["seed"]))
    lines = row["text_on_image"].split(" | ")
    w, h = rng.choice(((1200, 900), (1080, 1440), (1240, 1600)))
    img = Image.new("RGB", (w, h), rng.choice(((255, 255, 255), (250, 246, 232))))
    d = ImageDraw.Draw(img)
    crayons = [(230, 40, 50), (30, 110, 220), (40, 160, 60), (250, 170, 0), (150, 60, 200)]
    # A sun, a house and stars, drawn with a shaky hand.
    sx, sy, r = w * 0.82, h * 0.14, min(w, h) * 0.07
    for k in range(12):
        a = math.pi * k / 6
        d.line((sx + math.cos(a) * r * 1.2, sy + math.sin(a) * r * 1.2, sx + math.cos(a) * r * 1.9,
                sy + math.sin(a) * r * 1.9), fill=(250, 170, 0), width=6)
    d.ellipse((sx - r, sy - r, sx + r, sy + r), outline=(250, 170, 0), width=8)
    hx, hy, s = w * 0.15, h * 0.62, min(w, h) * 0.2
    d.rectangle((hx, hy, hx + s, hy + s), outline=rng.choice(crayons), width=7)
    d.polygon([(hx - s * 0.1, hy), (hx + s / 2, hy - s * 0.6), (hx + s * 1.1, hy)], outline=rng.choice(crayons), width=7)
    for _ in range(rng.randint(5, 9)):
        art.star(d, rng.uniform(0.05, 0.6) * w, rng.uniform(0.05, 0.3) * h, min(w, h) * 0.03, rng.choice(crayons))
    y = h * 0.25
    for k, text in enumerate(lines):
        size = int(min(w, h) * (0.09 if k == 0 else 0.06))
        x = w * 0.4 - D.width(text, "hand", size) / 2 + w * 0.1
        for j, ch in enumerate(text):
            f = D.font(D.FACES["hand"]["latn"], size)
            d.text((x, y + rng.uniform(-size * 0.08, size * 0.08)), ch, font=f, fill=crayons[(j + k) % len(crayons)],
                   anchor="ls")
            x += f.getlength(ch) * rng.uniform(0.95, 1.15)
        y += size * 1.5
    img = img.rotate(rng.uniform(-3, 3), expand=False, fillcolor=(255, 255, 255))
    if row["folder"] == CAMERA:
        img = art.shade(img, rng)
    return D.press(img, rng, 1, (75, 90))


def banner_photo(row):
    rng = random.Random(int(row["seed"]))
    w, h = rng.choice(((4000, 3000), (3000, 4000), (1600, 1200)))
    wall = rng.choice(((236, 222, 196), (210, 226, 236), (240, 214, 214), (228, 228, 228)))
    img = Image.new("RGB", (w, h), wall)
    d = ImageDraw.Draw(img)
    d.rectangle((0, h * 0.72, w, h), fill=(150, 110, 80))
    d.rectangle((w * 0.62, h * 0.18, w * 0.9, h * 0.55), fill=(170, 200, 230), outline=(250, 250, 250), width=w // 100)
    d.rounded_rectangle((w * 0.08, h * 0.55, w * 0.55, h * 0.8), w // 60, fill=rng.choice(((90, 60, 120), (60, 90, 80))))
    for k in range(14):  # Bunting.
        x = w * (0.05 + 0.06 * k)
        d.polygon([(x, h * 0.12), (x + w * 0.05, h * 0.12), (x + w * 0.025, h * 0.18)],
                  fill=rng.choice(((230, 60, 70), (250, 190, 40), (60, 150, 220), (80, 180, 90))))
    text = row["text_on_image"]
    size = int(w * 0.05)
    bw = D.width(text, "baloo", size) + size
    d.rectangle((w * 0.08, h * 0.24, w * 0.08 + bw, h * 0.24 + size * 1.8), fill=(20, 20, 60))
    layer = D.paint_line(text, "baloo", size, (255, 215, 90), rng, fill_kind="gold")
    img = D.place(img, layer, (int(w * 0.08), int(h * 0.24), int(w * 0.08 + bw), int(h * 0.24 + size * 1.8)))
    img = art.shade(img.filter(ImageFilter.GaussianBlur(w / 1500)), rng)
    return D.press(img, rng, 1, (80, 92))


def draw(row):
    kind = row["kind"]
    if row["group"] == "card":
        return wave_card(row)
    if kind == "calendar":
        return calendar(row)
    if kind == "child_drawing":
        return child_drawing(row)
    if kind == "banner_photo":
        return banner_photo(row)
    if kind in ("invitation", "deity"):
        look = random.Random(int(row["seed"])).choice(("plain_bold", "ornate_script", "on_flowers", "gold_glitter"))
        return D.draw_card({**row, "style": look, "kind": "personal" if kind == "invitation" else "devotional"})
    ticket = kind == "party_ticket"
    return D.draw_paper({**row, "kind": "ticket" if ticket else kind,
                         "style": random.Random(int(row["seed"])).choice(("paper", "paper_pressed", "paper_tinted"))})


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--plan", action="store_true", help="only write new_year.csv")
    parser.add_argument("--out", default=str(ROOT / "out" / "new_year" / "gallery"))
    parser.add_argument("--only", default="", help="ids, separated by commas")
    args = parser.parse_args()
    if args.plan or not CSV.exists():
        write_csv(plan())
        print(f"wrote {CSV}")
        if args.plan:
            return
    rows = D.read_csv(CSV)
    if rows != [{k: str(v) for k, v in r.items()} for r in plan()]:
        sys.exit("new_year.csv is not what plan() makes. Run with --plan and commit it.")
    only = set(filter(None, args.only.split(",")))
    out = Path(args.out)
    done = 0
    for row in rows:
        if only and row["id"] not in only:
            continue
        D.save(row, draw(row), out)
        done += 1
        if done % 50 == 0:
            print(f"{done} drawn")
    print(f"{done} images in {out}")


if __name__ == "__main__":
    main()
