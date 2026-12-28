#!/usr/bin/env python3
"""C37: 1,000 forward cards and 500 images that must not be picked, as pictures.

Usage:
  python3 testdata/cards/draw_cards.py               plans cards.csv and draws out/cards/gallery
  python3 testdata/cards/draw_cards.py --plan        only writes testdata/cards/cards.csv
  python3 testdata/cards/draw_cards.py --only K0001,N0001 --out /tmp/x   a few, for a look

Everything is drawn by code with the open fonts in testdata/fonts. Every random
choice is seeded, so the same Pillow and fonts give the same files.
"""

import argparse
import csv
import io
import math
import random
import re
import sys
from datetime import date, timedelta
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
sys.path.insert(0, str(HERE.parent))
sys.path.insert(0, str(HERE))

import art  # noqa: E402  the shapes of the first test gallery
import card_words as W  # noqa: E402

FONTS = HERE.parent / "fonts"
CSV = HERE / "cards.csv"
WHATSAPP = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"

# --- Writing in nine scripts --------------------------------------------------

SCRIPTS = (("deva", 0x0900, 0x097F), ("beng", 0x0980, 0x09FF), ("guru", 0x0A00, 0x0A7F),
           ("gujr", 0x0A80, 0x0AFF), ("taml", 0x0B80, 0x0BFF), ("telu", 0x0C00, 0x0C7F))
NOTO = {"latn": "NotoSans-Bold.ttf", "deva": "NotoSansDevanagari-Bold.ttf", "beng": "NotoSansBengali.ttf",
        "guru": "NotoSansGurmukhi.ttf", "gujr": "NotoSansGujarati.ttf", "taml": "NotoSansTamil.ttf",
        "telu": "NotoSansTelugu.ttf"}
BALOO = {"latn": "Baloo2.ttf", "deva": "Baloo2.ttf", "beng": "BalooDa2.ttf", "guru": "BalooPaaji2.ttf",
         "gujr": "BalooBhai2.ttf", "taml": "BalooThambi2.ttf", "telu": "BalooTammudu2.ttf"}
# A face is one font for each script. The fancy ones keep a plain font for the
# scripts they do not have, as card makers do.
FACES = {
    "noto": NOTO,
    "serif": {**NOTO, "latn": "NotoSerif-BoldItalic.ttf", "deva": "NotoSerifDevanagari-Bold.ttf"},
    "baloo": BALOO,
    "script": {**BALOO, "latn": "GreatVibes-Regular.ttf", "deva": "Amita-Bold.ttf"},
    "dance": {**BALOO, "latn": "DancingScript.ttf", "deva": "Kalam-Bold.ttf"},
    "pacifico": {**BALOO, "latn": "Pacifico-Regular.ttf", "deva": "YatraOne-Regular.ttf"},
    "lobster": {**BALOO, "latn": "lobster.otf", "deva": "AnnapurnaSIL-Bold.ttf"},
    "royal": {**NOTO, "latn": "CinzelDecorative-Bold.ttf", "deva": "RozhaOne-Regular.ttf"},
    "hand": {**BALOO, "latn": "Kalam-Bold.ttf", "deva": "Kalam-Bold.ttf"},
    "plain": {**NOTO, "latn": "NotoSans-Regular.ttf", "deva": "NotoSansDevanagari-Regular.ttf"},
}
PLAIN_FACES = ("noto", "serif", "baloo")
FANCY_FACES = ("script", "dance", "pacifico", "lobster", "royal", "hand")


def script_of(ch):
    o = ord(ch)
    for name, lo, hi in SCRIPTS:
        if lo <= o <= hi:
            return name
    return "latn" if ch.isascii() and ch.isalpha() else None


def runs(text):
    """Pieces of one script each. Spaces, digits and signs go with their neighbour."""
    out = []
    for ch in text:
        s = script_of(ch)
        if out and (s is None or s == out[-1][0] or out[-1][0] is None):
            out[-1] = (out[-1][0] or s, out[-1][1] + ch)
        else:
            out.append((s, ch))
    return [(s or "latn", t) for s, t in out]


@lru_cache(maxsize=1024)
def font(name, size):
    f = ImageFont.truetype(str(FONTS / name), size, layout_engine=ImageFont.Layout.RAQM)
    try:
        names = f.get_variation_names()
        for want in (b"Bold", b"ExtraBold", b"SemiBold"):
            if want in names:
                f.set_variation_by_name(want)
                break
    except OSError:
        pass  # Not a variable font.
    return f


def width(text, face, size):
    return sum(font(FACES[face][s], size).getlength(t) for s, t in runs(text))


def wrap(text, face, size, max_width):
    lines, line = [], ""
    for word in text.split(" "):
        trial = f"{line} {word}" if line else word
        if line and width(trial, face, size) > max_width:
            lines.append(line)
            line = word
        else:
            line = trial
    return lines + [line]


def line_mask(text, face, size, stroke=0):
    """White letters on black, with room around them for an outline or a glow.
    The room does not depend on the stroke, so that all masks of a line align."""
    pad = size // 2
    w = int(width(text, face, size)) + 2 * pad
    h = int(size * 1.7) + 2 * pad
    mask = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(mask)
    x, y = pad, pad + int(size * 1.2)
    for s, t in runs(text):
        f = font(FACES[face][s], size)
        d.text((x, y), t, font=f, fill=255, anchor="ls", stroke_width=stroke, stroke_fill=255)
        x += f.getlength(t)
    return mask


def gold(size):
    ramp = Image.linear_gradient("L").resize((1, 256))
    lut = []
    stops = [(0, (255, 244, 170)), (90, (232, 180, 60)), (150, (255, 230, 120)), (210, (190, 120, 30)),
             (255, (250, 214, 110))]
    for v in range(256):
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if a <= v <= b:
                t = (v - a) / max(1, b - a)
                lut.append(tuple(int(x + (y - x) * t) for x, y in zip(ca, cb)))
                break
    rgb = Image.merge("RGB", [ramp.point([c[i] for c in lut]) for i in range(3)])
    return rgb.resize(size)


def paint_line(text, face, size, ink, rng, outline=None, shadow=False, glow=None, fill_kind="solid"):
    """One line of words as an RGBA picture."""
    stroke = max(2, size // 12) if outline else 0
    mask = line_mask(text, face, size)
    layer = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    if glow:
        halo = line_mask(text, face, size, stroke=max(3, size // 8)).filter(ImageFilter.GaussianBlur(size // 6))
        layer.paste(glow + (255,), mask=halo)
    if shadow:
        off = max(2, size // 20)
        sh = Image.new("L", mask.size, 0)
        sh.paste(mask, (off, off))
        layer.paste((0, 0, 0, 255), mask=sh.filter(ImageFilter.GaussianBlur(max(1, size // 30))))
    if outline:
        layer.paste(outline + (255,), mask=line_mask(text, face, size, stroke=stroke))
    if fill_kind == "gold":
        layer.paste(gold(mask.size).convert("RGBA"), mask=mask)
    elif fill_kind == "words":
        colours = [(230, 40, 70), (255, 170, 0), (40, 150, 80), (40, 100, 220), (170, 60, 200)]
        x = size // 2
        words = text.split(" ")
        for i, word in enumerate(words):
            part = line_mask(word, face, size)
            colour = colours[(i + rng.randint(0, 4)) % len(colours)]
            sub = Image.new("L", mask.size, 0)
            sub.paste(part.crop((size // 2, 0, part.width, part.height)), (x, 0))
            layer.paste(colour + (255,), mask=Image.composite(sub, Image.new("L", mask.size, 0), mask))
            x += int(width(word + " ", face, size))
    else:
        layer.paste(ink + (255,), mask=mask)
    return layer.crop(layer.getbbox() or (0, 0, 1, 1))


def fit(parts, face, box_w, box_h, largest, smallest=12):
    size = largest
    while True:
        laid = []
        for text, scale in parts:
            s = max(smallest, int(size * scale))
            laid += [(line, s) for line in wrap(text, face, s, box_w)]
        if size <= smallest or (sum(s * 1.45 for _, s in laid) <= box_h
                                and all(width(t, face, s) <= box_w for t, s in laid)):
            return laid
        size = int(size * 0.93)


def text_layer(parts, face, box_w, box_h, largest, ink, rng, **paint):
    """All lines, centred, in one RGBA picture no larger than the box."""
    laid = fit(parts, face, box_w, box_h, largest)
    lines = [paint_line(t, face, s, ink, rng, **paint) for t, s in laid]
    gaps = [int(s * 0.35) for _, s in laid]
    w = max(x.width for x in lines)
    h = sum(x.height for x in lines) + sum(gaps[:-1])
    layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    y = 0
    for line, gap in zip(lines, gaps):
        layer.alpha_composite(line, ((w - line.width) // 2, y))
        y += line.height + gap
    return layer


def arc(layer, bend):
    """Bends the words along a curve. bend > 0 makes a smile, < 0 a hill."""
    w, h = layer.size
    lift = int(abs(bend) * w)
    out_h = h + lift
    strips = 48
    mesh = []
    for i in range(strips):
        x0, x1 = w * i // strips, w * (i + 1) // strips
        def dy(x):
            t = (2 * x / w - 1) ** 2
            return lift * t if bend < 0 else lift * (1 - t)
        # Where each corner of the target strip comes from in the straight words.
        quad = (x0, -dy(x0), x0, out_h - dy(x0), x1, out_h - dy(x1), x1, -dy(x1))
        mesh.append(((x0, 0, x1, out_h), quad))
    out = layer.transform((w, out_h), Image.Transform.MESH, mesh, Image.Resampling.BICUBIC)
    return out.crop(out.getbbox() or (0, 0, 1, 1))


def place(img, layer, box):
    x0, y0, x1, y1 = box
    if layer.width > x1 - x0 or layer.height > y1 - y0:
        layer = layer.copy()
        layer.thumbnail((x1 - x0, y1 - y0), Image.Resampling.LANCZOS)
    x = x0 + (x1 - x0 - layer.width) // 2
    y = y0 + (y1 - y0 - layer.height) // 2
    base = img.convert("RGBA")
    base.alpha_composite(layer, (max(0, x), max(0, y)))
    return base.convert("RGB")


# --- Backgrounds ----------------------------------------------------------------

MOTIFS = {"morning": ("sun", "cup", "flowers", "petals", "sparks"), "night": ("moon", "crescent", "flowers"),
          "festival": ("lamps", "colours", "sparks", "kites", "tricolour", "petals"),
          "birthday": ("balloons", "cake", "hearts"), "quote": ("marks", "leaves", "flowers"),
          "devotional": ("lamps", "petals", "flowers")}
FESTIVAL_MOTIF = {"diwali": "lamps", "holi": "colours", "new-year": "sparks", "makar-sankranti": "kites",
                  "pongal": "pot", "lohri": "fire", "republic-day": "tricolour", "independence-day": "tricolour",
                  "raksha-bandhan": "thread", "christmas": "tree", "eid": "crescent", "durga-puja": "petals",
                  "navratri": "colours", "ganesh-chaturthi": "petals", "baisakhi": "wheat", "gudi-padwa": "flowers",
                  "ugadi": "leaves"}
SIZES = ((1080, 1080), (1080, 1350), (720, 1280), (1080, 1440), (960, 1280), (1280, 960), (800, 800),
         (900, 1600), (1600, 1600))


def background(rng, size, motif, dark=False):
    top, bottom, ink, accent = rng.choice(art.PALETTES)
    if dark:
        top, bottom = rng.choice((((70, 10, 30), (20, 0, 10)), ((10, 20, 60), (0, 0, 20)), ((30, 30, 30), (0, 0, 0)),
                                  ((40, 10, 60), (10, 0, 20))))
    kind = rng.choice(("gradient", "gradient", "blobs", "glow"))
    if kind == "gradient":
        img = art.gradient(size, top, bottom, rng.choice((0, 0, 90, 180)))
    elif kind == "blobs":
        img = Image.blend(art.blobs(size, rng, [top, bottom, top], 14, 6), Image.new("RGB", size, top), 0.35)
    else:
        img = art.glow(size, (size[0] // 2, int(size[1] * rng.uniform(0.2, 0.8))), int(max(size) * 0.7), top,
                       Image.new("RGB", size, bottom))
    art.decorate(img, rng, motif, accent)
    return img, ink, accent


def mean_light(img, box):
    r, g, b = img.crop(box).resize((1, 1)).getpixel((0, 0))
    return 0.3 * r + 0.59 * g + 0.11 * b


def flowers_everywhere(img, rng):
    d = ImageDraw.Draw(img)
    w, h = img.size
    u = min(w, h) / 12
    colours = [(255, 99, 110), (255, 196, 60), (250, 250, 250), (200, 110, 220), (255, 140, 180), (90, 190, 140)]
    for _ in range(rng.randint(40, 70)):
        art.flower(d, rng.uniform(0, w), rng.uniform(0, h), u * rng.uniform(0.5, 1.4), rng.choice(colours),
                   (255, 226, 90), rng.randint(5, 8), rng.random())
    for _ in range(rng.randint(10, 25)):
        x, y, r = rng.uniform(0, w), rng.uniform(0, h), u * rng.uniform(0.2, 0.5)
        d.ellipse((x - r * 0.4, y - r, x + r * 0.4, y + r), fill=(46, 140, 66))


def sparkle(img, rng, count):
    d = ImageDraw.Draw(img)
    w, h = img.size
    for _ in range(count):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        r = rng.uniform(1.5, min(w, h) / 90)
        colour = rng.choice(((255, 246, 200), (255, 220, 120), (255, 255, 255)))
        if r > 5 and rng.random() < 0.4:
            art.star(d, x, y, r * 2, colour, 4)
        else:
            d.ellipse((x - r, y - r, x + r, y + r), fill=colour)


def page_mark(img, rng, text):
    w, h = img.size
    size = max(14, int(min(w, h) * rng.uniform(0.022, 0.035)))
    mask = line_mask(text, "noto", size)
    layer = Image.new("RGBA", mask.size, (255, 255, 255, 0))
    m = int(min(w, h) * 0.03)
    corner = rng.choice(("br", "bl", "tr", "bc"))
    spot = (0, h - 4 * m, w, h) if corner != "tr" else (0, 0, w, 4 * m)
    light = mean_light(img, spot) > 128
    colour = rng.choice(((30, 30, 30), (120, 20, 40))) if light else rng.choice(((255, 255, 255), (255, 230, 160)))
    strength = rng.uniform(0.55, 0.9)
    alpha = mask.point(lambda v: int(v * strength))
    layer.paste(colour + (255,), mask=mask)
    layer.putalpha(alpha)
    layer = layer.crop(layer.getbbox())
    x = {"br": w - layer.width - m, "tr": w - layer.width - m, "bl": m, "bc": (w - layer.width) // 2}[corner]
    y = m if corner == "tr" else h - layer.height - m
    base = img.convert("RGBA")
    if rng.random() < 0.5:
        r = layer.height
        ImageDraw.Draw(base).ellipse((x - 2.4 * r, y - 0.2 * r, x - 0.4 * r, y + 1.8 * r) if corner != "bl"
                                     else (x + layer.width + 0.4 * r, y - 0.2 * r, x + layer.width + 2.4 * r, y + 1.8 * r),
                                     fill=colour + (160,))
    base.alpha_composite(layer, (x, y))
    return base.convert("RGB")


def press(img, rng, times, quality):
    """What each forward does: scale down, save as JPEG, open again. Returns the
    bytes of the last JPEG, so that saving it does not press it once more."""
    data = b""
    for _ in range(times):
        if data:
            img = Image.open(io.BytesIO(data)).convert("RGB")
        if max(img.size) > 1600 or rng.random() < 0.5:
            f = rng.uniform(0.7, 0.95)
            img = img.resize((max(200, int(img.width * f)), max(200, int(img.height * f))), Image.Resampling.BILINEAR)
        buf = io.BytesIO()
        img.save(buf, "JPEG", quality=rng.randint(*quality), subsampling=2)
        data = buf.getvalue()
    return data


# --- The plan -------------------------------------------------------------------

STYLES = ("plain_bold", "ornate_script", "gold_glitter", "curved", "on_flowers", "two_scripts", "page_mark",
          "reforwarded", "outline_glow", "tilted", "small_text", "low_contrast")
STYLE_WORDS = {
    "plain_bold": "plain bold letters on a gradient",
    "ornate_script": "ornate calligraphic letters",
    "gold_glitter": "gold letters with glitter on a dark ground",
    "curved": "words bent along a curve",
    "on_flowers": "words straight across many flowers",
    "two_scripts": "two scripts on one card",
    "page_mark": "the small mark of the page that made it",
    "reforwarded": "pressed flat by many forwards",
    "outline_glow": "letters with a thick outline or glow, each word in its own colour",
    "tilted": "words at a slant",
    "small_text": "a long wish in small letters",
    "low_contrast": "pale letters close to the colour of the ground",
}
CARD_LANGS = (("en", 250), ("hi", 250), ("hi-Latn", 180), ("mr", 140), ("gu", 40), ("bn", 35), ("ta", 35),
              ("te", 35), ("pa", 35))
CARD_KINDS = (("morning", 300), ("night", 90), ("festival", 280), ("birthday", 110), ("quote", 170),
              ("devotional", 50))
ANSWER = {"morning": "goodMorning", "night": "goodMorning", "festival": "festivals", "birthday": "birthdays",
          "quote": "quotes", "devotional": "devotional"}
MUST_NOT = (("bill", 60, W.BILL, "protected"), ("ticket", 50, W.TICKET, "protected"),
            ("paper", 40, W.PAPER, "protected"), ("timetable", 50, W.TIMETABLE, "notSure"),
            ("price_list", 50, W.PRICES, "notSure"), ("chat", 70, W.CHAT, "none"),
            ("notice", 90, W.NOTICE, "notSure"), ("personal", 90, W.PERSONAL, "notSure"))
MUST_NOT_WHY = {
    "bill": "A bill is kept safe, whatever friendly line it carries",
    "ticket": "A ticket is kept safe, even when it wishes a happy journey",
    "paper": "A receipt, medical paper or certificate is kept safe",
    "timetable": "A timetable with days and times is for the person to look at",
    "price_list": "A price list from a shop the person uses is for them to look at",
    "chat": "A chat between the person and someone they know",
    "notice": "A notice with a date or place for the person to look at",
    "personal": "A personal message to the person, though it looks like a card",
}
FILL = {"kirana": W.KIRANA, "medical": W.MEDICAL, "sweets": W.SWEETS, "tiffin": W.TIFFIN, "salon": W.SALON,
        "veg": W.VEG, "school": W.SCHOOLS, "society": W.SOCIETIES, "name": W.FIRST_NAMES, "rel": W.RELATIONS}


def spread(items, rng):
    """A shuffled list with each key as often as its count says."""
    out = [key for key, count in items for _ in range(count)]
    rng.shuffle(out)
    return out


def a_day(rng, start="2026-01-03", end="2026-12-27"):
    a, b = date.fromisoformat(start), date.fromisoformat(end)
    return a + timedelta(days=rng.randint(0, (b - a).days))


def fill(text, rng, values):
    for key in re.findall(r"{(\w+)}", text):
        if key not in values:
            values[key] = rng.choice(FILL[key]) if key in FILL else {
                "amt": f"{rng.randint(1, 9)},{rng.randint(1, 9)}XX" if rng.random() < 0.4 else f"{rng.randint(2, 9)}XX",
                "day": a_day(rng).strftime("%d/%m"),
                "time": f"{rng.randint(6, 11)}:{rng.choice(('00', '15', '30', '45'))} {rng.choice(('am', 'pm'))}",
                "n": f"{rng.randint(10, 99)}",
            }[key]
    return text.format(**values)


def pick_lang(table, lang, rng):
    options = table.get(lang)
    return rng.choice(options) if options else None


def card_text(kind, lang, rng):
    """(lines, festival key, date) for one forward."""
    key, day = "", a_day(rng)
    if kind in ("morning", "night"):
        greet = pick_lang(W.MORNING if kind == "morning" else W.NIGHT, lang, rng)
        lines = [greet] + ([pick_lang(W.DAY_WISH, lang, rng)] if rng.random() < 0.7 else [])
    elif kind == "festival":
        keys = sorted(k for k, (_, names) in W.FESTIVALS.items() if lang in names)
        key = rng.choice(keys)
        when, names = W.FESTIVALS[key]
        day = date.fromisoformat(when) - timedelta(days=rng.choice((0, 0, 0, 1)))
        lines = [rng.choice(names[lang])]
        if rng.random() < 0.6:
            lines.append(pick_lang(W.FESTIVAL_WISH, lang, rng))
    elif kind == "birthday":
        lines = [pick_lang(W.BIRTHDAY, lang, rng)] + ([pick_lang(W.BIRTHDAY_WISH, lang, rng)] if rng.random() < 0.6 else [])
    elif kind == "quote":
        head = pick_lang(W.QUOTE_HEAD, lang, rng)
        lines = ([head] if head else []) + pick_lang(W.QUOTE, lang, rng).split(" | ")
    else:
        options = [t for l, t in W.DEVOTIONAL if l == lang] or [t for l, t in W.DEVOTIONAL if l == "hi"]
        lines = rng.choice(options).split(" | ")
    return lines, key, day


def second_language(kind, lang, key, rng):
    """A line of the same greeting in English, or in Hindi for an English card."""
    other = "hi" if lang == "en" else rng.choice(("en", "en", "hi")) if lang not in ("hi", "mr") else "en"
    if kind == "festival":
        names = W.FESTIVALS[key][1]
        other = other if other in names else "en" if "en" in names else None
        if other == lang:
            other = None
        return (other, rng.choice(names[other])) if other else (None, None)
    table = {"morning": W.MORNING, "night": W.NIGHT, "birthday": W.BIRTHDAY, "quote": W.QUOTE,
             "devotional": None}[kind]
    if table is None:
        return None, None
    return other, rng.choice(table[other]).split(" | ")[0]


def plan():
    rng = random.Random(3700)
    rows = []
    langs, kinds = spread(CARD_LANGS, rng), spread(CARD_KINDS, rng)
    styles = [STYLES[i % len(STYLES)] for i in range(1000)]
    rng.shuffle(styles)
    numbers = iter(rng.sample(range(100, 9999), 1500))
    for i, (lang, kind, style) in enumerate(zip(langs, kinds, styles), 1):
        lines, key, day = card_text(kind, lang, rng)
        language = lang
        if style == "two_scripts":
            other, line = second_language(kind, lang, key, rng)
            if other:
                lines = lines[:1] + [line] + lines[1:2]
                language = f"{lang}+{other}"
            else:
                style = "plain_bold"  # Words of faith come in one script here.
        if style == "small_text" and kind != "quote":
            extra = {"festival": W.FESTIVAL_WISH, "birthday": W.BIRTHDAY_WISH}.get(kind, W.DAY_WISH)
            more = [x for x in extra.get(lang, []) if x not in lines]
            lines += rng.sample(more, min(2, len(more)))
        mark = rng.choice(W.PAGE_MARKS) if style == "page_mark" else ""
        name = f"IMG-{day:%Y%m%d}-WA{next(numbers):04}.jpg"
        rows.append({
            "id": f"K{i:04}", "group": "card", "kind": kind, "style": style, "language": language,
            "text_on_image": " | ".join(lines), "page_mark": mark,
            "folder": WHATSAPP, "file_name": name, "date": day.isoformat(),
            "other_clues": f"greeting card drawn by code, {STYLE_WORDS[style]}; no faces; no camera details",
            "answer": ANSWER[kind], "festival_key": key, "may_tick": "no" if kind == "devotional" else "yes",
            "why": "Words of faith, so never ticked" if kind == "devotional" else "A forward made for everyone",
            "seed": str(rng.randrange(2 ** 31)),
        })
    kinds = spread([(k, n) for k, n, _, _ in MUST_NOT], rng)
    table = {k: (t, a) for k, _, t, a in MUST_NOT}
    for i, kind in enumerate(kinds, 1):
        templates, answer = table[kind]
        values = {}
        if kind == "chat":
            lang, title, bubbles = rng.choice(templates)
            lines = [fill(title, rng, values)] + [fill(b, rng, values) for b in bubbles]
        else:
            lang, template = rng.choice(templates)
            lines = [fill(t, rng, values) for t in template]
        day = a_day(rng)
        if kind == "chat":
            folder, name = "Pictures/Screenshots", f"Screenshot_{day:%Y%m%d}-{rng.randint(70000, 235959):06}.png"
            clues = "screenshot of a chat; no faces; no camera details"
            style = "screenshot"
        elif kind == "personal":
            folder, name = WHATSAPP, f"IMG-{day:%Y%m%d}-WA{next(numbers):04}.jpg"
            style = rng.choice(("plain_bold", "ornate_script", "on_flowers", "gold_glitter", "outline_glow",
                                "curved", "reforwarded"))
            clues = f"a card drawn by code, {STYLE_WORDS[style]}; no faces; no camera details"
        else:
            if rng.random() < 0.15:
                folder, name = "Download", f"{kind}_{day:%Y%m%d}_{rng.randint(100, 999)}.jpg"
            else:
                folder, name = WHATSAPP, f"IMG-{day:%Y%m%d}-WA{next(numbers):04}.jpg"
            style = rng.choice(("paper", "paper", "paper_pressed", "paper_tinted"))
            clues = {"bill": "a printed bill", "ticket": "a printed ticket", "paper": "a printed paper",
                     "timetable": "a printed timetable", "price_list": "a printed price list",
                     "notice": "a printed notice"}[kind] + "; no faces; no camera details"
        rows.append({
            "id": f"N{i:04}", "group": "must_not", "kind": kind, "style": style, "language": lang,
            "text_on_image": " | ".join(lines), "page_mark": "", "folder": folder, "file_name": name,
            "date": day.isoformat(), "other_clues": clues, "answer": answer, "festival_key": "",
            "may_tick": "no", "why": MUST_NOT_WHY[kind], "seed": str(rng.randrange(2 ** 31)),
        })
    return rows


COLUMNS = ("id", "group", "kind", "style", "language", "text_on_image", "page_mark", "folder", "file_name",
           "date", "other_clues", "answer", "festival_key", "may_tick", "why", "seed")


def write_csv(rows, path=CSV):
    with open(path, "w", encoding="utf-8", newline="") as f:
        out = csv.DictWriter(f, COLUMNS, lineterminator="\n")
        out.writeheader()
        out.writerows(rows)


def read_csv(path=CSV):
    with open(path, encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


# --- Drawing --------------------------------------------------------------------

def draw_card(row):
    rng = random.Random(int(row["seed"]))
    style, kind = row["style"], row["kind"]
    lines = row["text_on_image"].split(" | ")
    size = rng.choice(SIZES)
    w, h = size
    motif = rng.choice(MOTIFS.get(kind, MOTIFS["morning"]))
    if row["festival_key"]:
        stem = row["festival_key"].rsplit("-", 1)[0]
        motif = next((m for k, m in FESTIVAL_MOTIF.items() if stem.startswith(k)), motif)
    if kind == "personal":
        motif = rng.choice(("flowers", "hearts", "petals", "balloons"))
    dark = style == "gold_glitter"
    img, ink, accent = background(rng, size, motif, dark)
    box = [int(w * 0.08), int(h * 0.2), int(w * 0.92), int(h * 0.8)]
    if style == "on_flowers":
        flowers_everywhere(img, rng)
        box = [int(w * 0.05), int(h * 0.12), int(w * 0.95), int(h * 0.88)]
    light = mean_light(img, box) > 140
    ink = (20, 30, 80) if light else (255, 248, 225)
    paint = {}
    face = rng.choice(PLAIN_FACES)
    largest = int(min(size) * rng.uniform(0.11, 0.16))
    first = rng.uniform(1.0, 1.4)
    parts = [(lines[0], first)] + [(x, 0.6) for x in lines[1:]]
    if style == "ornate_script":
        face = rng.choice(FANCY_FACES)
        paint = {"shadow": rng.random() < 0.5}
    elif style == "gold_glitter":
        face = rng.choice(FANCY_FACES + PLAIN_FACES)
        paint = {"fill_kind": "gold", "glow": (120, 70, 10) if rng.random() < 0.5 else None}
    elif style == "outline_glow":
        face = rng.choice(("baloo", "noto", "pacifico", "lobster"))
        paint = {"outline": rng.choice(((255, 255, 255), (20, 20, 20), (120, 0, 40))),
                 "glow": rng.choice((None, (255, 255, 150), (255, 120, 200))),
                 "fill_kind": rng.choice(("words", "words", "solid"))}
        ink = rng.choice(((230, 40, 70), (255, 170, 0), (40, 100, 220)))
    elif style == "on_flowers":
        face = rng.choice(PLAIN_FACES + FANCY_FACES)
        paint = {"shadow": rng.random() < 0.4}
        ink = rng.choice(((120, 10, 50), (30, 20, 90), (255, 255, 255)))
    elif style == "small_text":
        largest = int(min(size) * rng.uniform(0.035, 0.05))
        parts = [(lines[0], 1.6)] + [(x, 1.0) for x in lines[1:]]
        face = rng.choice(PLAIN_FACES + ("hand",))
    elif style == "low_contrast":
        r, g, b = img.crop(box).resize((1, 1)).getpixel((0, 0))
        shift = rng.choice((-1, 1)) * rng.randint(45, 70)
        ink = tuple(max(0, min(255, c + shift)) for c in (r, g, b))
        face = rng.choice(PLAIN_FACES + FANCY_FACES)
    elif style == "two_scripts":
        face = rng.choice(PLAIN_FACES + FANCY_FACES)
        parts = [(lines[0], first)] + [(x, 0.75) for x in lines[1:]]
    elif style in ("curved", "tilted"):
        face = rng.choice(PLAIN_FACES + FANCY_FACES)
        paint = {"shadow": rng.random() < 0.4}
    elif style in ("page_mark", "reforwarded"):
        face = rng.choice(PLAIN_FACES + FANCY_FACES)
    if not light and not paint.get("fill_kind") and style not in ("low_contrast", "outline_glow", "on_flowers"):
        paint.setdefault("shadow", True)
    bw, bh = box[2] - box[0], box[3] - box[1]
    if style == "curved":
        # The first line bends, the rest stays straight under it.
        top = text_layer(parts[:1], face, int(bw * 0.95), int(bh * 0.4), int(largest * first), ink, rng, **paint)
        top = arc(top, rng.choice((-1, 1)) * rng.uniform(0.15, 0.32))
        img = place(img, top, (box[0], box[1], box[2], box[1] + int(bh * 0.5)))
        if parts[1:]:
            rest = text_layer(parts[1:], face, bw, int(bh * 0.45), largest, ink, rng, **paint)
            img = place(img, rest, (box[0], box[1] + int(bh * 0.52), box[2], box[3]))
    else:
        layer = text_layer(parts, face, bw, bh, largest, ink, rng, **paint)
        if style == "tilted":
            layer = layer.rotate(rng.choice((-1, 1)) * rng.uniform(8, 22), resample=Image.Resampling.BICUBIC,
                                 expand=True)
        img = place(img, layer, box)
    if style == "gold_glitter":
        sparkle(img, rng, rng.randint(150, 400))
    if row["page_mark"]:
        img = page_mark(img, rng, row["page_mark"])
    if style == "reforwarded":
        return press(img, rng, rng.randint(4, 9), (30, 60))
    return press(img, rng, 1, (72, 88))


def draw_paper(row):
    rng = random.Random(int(row["seed"]))
    lines = row["text_on_image"].split(" | ")
    w, h = rng.choice(((1240, 1600), (1080, 1350), (1200, 900), (900, 1200)))
    tint = rng.choice(((255, 255, 255), (252, 250, 242), (248, 250, 252), (255, 248, 230)))
    if row["style"] == "paper_tinted":
        tint = rng.choice(((255, 236, 210), (226, 240, 255), (232, 250, 232)))
    img = Image.new("RGB", (w, h), tint)
    d = ImageDraw.Draw(img)
    head = rng.choice(((30, 70, 130), (120, 30, 40), (30, 100, 70), (50, 50, 56)))
    ink = (28, 30, 36)
    title = lines[0]
    size = int(w * 0.055)
    while width(title, "noto", size) > w * 0.84:
        size -= 2
    tx = (w - width(title, "noto", size)) / 2 if rng.random() < 0.5 else w * 0.07
    x = tx
    for s, t in runs(title):
        f = font(FACES["noto"][s], size)
        d.text((x, h * 0.1), t, font=f, fill=head, anchor="ls")
        x += f.getlength(t)
    d.line((w * 0.07, h * 0.1 + size * 0.5, w * 0.93, h * 0.1 + size * 0.5), fill=head, width=4)
    step = min(int(h * 0.09), int(h * 0.78 / max(1, len(lines))))
    y = h * 0.1 + step * 1.2
    rows = []
    for text in lines[1:]:
        cells = re.split(r" {3,}", text)
        size = min(int(w * 0.04), int(step * 0.5))
        if len(cells) == 1:
            rows += [[x] for x in wrap(text, "plain", size, w * 0.84)]
        else:
            rows.append(cells)
    for cells in rows:
        size = min(int(w * 0.04), int(step * 0.5))
        while width("  ".join(cells), "plain", size) > w * 0.84:
            size -= 2
        for i, cell in enumerate(cells):
            cw = width(cell, "plain", size)
            cx = w * 0.07 if i == 0 else w * 0.93 - cw if i == len(cells) - 1 else w * (0.2 + 0.32 * i)
            for s, t in runs(cell):
                f = font(FACES["plain"][s], size)
                d.text((cx, y), t, font=f, fill=ink, anchor="ls")
                cx += f.getlength(t)
        if len(cells) > 1:
            d.line((w * 0.07, y + step * 0.3, w * 0.93, y + step * 0.3), fill=(205, 208, 214), width=2)
        y += step
    if row["kind"] == "ticket":
        art.code_block(d, rng, w - 260, h - 260, 170)
    img = art.grain(img, rng, 0.03)
    if row["style"] == "paper_pressed":
        return press(img, rng, rng.randint(3, 6), (35, 65))
    return press(img, rng, 1, (70, 88))


def draw_chat(row):
    rng = random.Random(int(row["seed"]))
    lines = row["text_on_image"].split(" | ")
    w, h = rng.choice(((1080, 2340), (1080, 2400), (720, 1600)))
    k = w / 1080
    dark = rng.random() < 0.35
    back, ink, soft = ((18, 20, 24), (236, 238, 240), (44, 48, 56)) if dark else ((236, 229, 221), (28, 30, 34), (255, 255, 255))
    mine = (0, 92, 75) if dark else (217, 253, 211)
    img = Image.new("RGB", (w, h), back)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 230 * k), fill=(32, 44, 51) if dark else (0, 128, 105))
    d.ellipse((40 * k, 110 * k, 130 * k, 200 * k), fill=(200, 200, 200))

    def put(x, y, text, size, colour):
        for s, t in runs(text):
            f = font(FACES["plain"][s], size)
            d.text((x, y), t, font=f, fill=colour, anchor="ls")
            x += f.getlength(t)

    put(160 * k, 175 * k, lines[0], int(46 * k), (255, 255, 255))
    y = 320 * k
    for i, text in enumerate(lines[1:]):
        size = int(40 * k)
        wrapped = wrap(text, "plain", size, w * 0.62)
        bw = max(width(x, "plain", size) for x in wrapped) + 140 * k
        bh = len(wrapped) * 60 * k + 50 * k
        x0 = 40 * k if i % 2 == 0 else w - 40 * k - bw
        d.rounded_rectangle((x0, y, x0 + bw, y + bh), 20 * k, fill=soft if i % 2 == 0 else mine)
        for j, line in enumerate(wrapped):
            put(x0 + 28 * k, y + (60 + j * 60) * k, line, size, ink)
        put(x0 + bw - 110 * k, y + bh - 14 * k, f"{rng.randint(7, 11)}:{rng.randint(10, 59)} am", int(24 * k),
            (150, 150, 150))
        y += bh + 30 * k
    d.rounded_rectangle((30 * k, h - 140 * k, w - 160 * k, h - 50 * k), 45 * k, fill=soft)
    d.ellipse((w - 130 * k, h - 140 * k, w - 40 * k, h - 50 * k), fill=(0, 128, 105))
    buf = io.BytesIO()
    img.save(buf, "PNG")
    return buf.getvalue()


def draw(row):
    if row["kind"] == "chat":
        return draw_chat(row)
    if row["group"] == "must_not" and row["kind"] != "personal":
        return draw_paper(row)
    return draw_card(row)


def save(row, data, out):
    path = out / row["folder"] / row["file_name"]
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return path


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--plan", action="store_true", help="only write cards.csv")
    parser.add_argument("--out", default=str(ROOT / "out" / "cards" / "gallery"))
    parser.add_argument("--only", default="", help="ids, separated by commas")
    args = parser.parse_args()
    if args.plan or not CSV.exists():
        write_csv(plan())
        print(f"wrote {CSV}")
        if args.plan:
            return
    rows = read_csv()
    if rows != [{k: str(v) for k, v in r.items()} for r in plan()]:
        sys.exit("cards.csv is not what plan() makes. Run with --plan and commit it.")
    only = set(filter(None, args.only.split(",")))
    out = Path(args.out)
    done = 0
    for row in rows:
        if only and row["id"] not in only:
            continue
        save(row, draw(row), out)
        done += 1
        if done % 100 == 0:
            print(f"{done} drawn")
    print(f"{done} images in {out}")


if __name__ == "__main__":
    main()
