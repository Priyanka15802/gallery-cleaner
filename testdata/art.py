"""Drawing for the test gallery. Pillow only, and every random choice is seeded."""

import math
import re
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

FONTS = Path(__file__).resolve().parent / "fonts"

# Latin font, Devanagari font.
STYLES = {
    "plain": ("NotoSans-Regular.ttf", "NotoSansDevanagari-Regular.ttf"),
    "bold": ("NotoSans-Bold.ttf", "NotoSansDevanagari-Bold.ttf"),
    "serif": ("NotoSerif-BoldItalic.ttf", "NotoSerifDevanagari-Bold.ttf"),
    "fancy": ("lobster.otf", "AnnapurnaSIL-Bold.ttf"),
}
CARD_STYLES = ("bold", "serif", "fancy")

PALETTES = [  # top, bottom, text, accent
    ((255, 214, 120), (242, 112, 89), (92, 20, 40), (255, 250, 225)),
    ((255, 240, 246), (249, 168, 200), (120, 16, 74), (214, 48, 120)),
    ((186, 230, 253), (59, 130, 200), (255, 255, 255), (255, 224, 102)),
    ((20, 24, 70), (88, 44, 120), (255, 244, 200), (255, 190, 60)),
    ((220, 252, 211), (92, 184, 110), (16, 66, 32), (255, 120, 90)),
    ((255, 251, 235), (252, 211, 120), (130, 50, 10), (200, 40, 40)),
    ((236, 233, 254), (150, 130, 240), (44, 20, 110), (255, 120, 170)),
    ((130, 10, 30), (60, 0, 20), (255, 220, 130), (255, 170, 40)),
    ((240, 253, 250), (110, 200, 195), (10, 70, 75), (250, 130, 60)),
    ((40, 40, 44), (10, 10, 12), (245, 245, 245), (240, 190, 70)),
]


# --- Text -------------------------------------------------------------------

@lru_cache(maxsize=512)
def font(name, size):
    # RAQM shapes Devanagari. Without it the matras land in the wrong place.
    return ImageFont.truetype(str(FONTS / name), size, layout_engine=ImageFont.Layout.RAQM)


def runs(text):
    """Split where letters change between Devanagari and Latin."""
    return re.findall(r"[^A-Za-z]*[\u0900-\u097f][^A-Za-z]*|[^\u0900-\u097f]+", text)


def pick(style, run, size):
    latin, deva = STYLES[style]
    return font(deva if re.search(r"[\u0900-\u097f]", run) else latin, size)


def width(text, style, size):
    return sum(pick(style, r, size).getlength(r) for r in runs(text))


def write(draw, x, y, text, style, size, fill, align="left", shadow=None):
    """Draw one line with its baseline at y."""
    if align != "left":
        w = width(text, style, size)
        x -= w / 2 if align == "centre" else w
    for run in runs(text):
        f = pick(style, run, size)
        if shadow:
            off = max(2, size // 24)
            draw.text((x + off, y + off), run, font=f, fill=shadow, anchor="ls")
        draw.text((x, y), run, font=f, fill=fill, anchor="ls")
        x += f.getlength(run)


def wrap(text, style, size, max_width):
    lines, line = [], ""
    for word in text.split(" "):
        trial = f"{line} {word}" if line else word
        if line and width(trial, style, size) > max_width:
            lines.append(line)
            line = word
        else:
            line = trial
    return lines + [line]


def fit(parts, style, box_w, box_h, largest):
    """The largest size at which every part fits. parts: [(text, scale)]"""
    size = largest
    while True:
        laid = []
        for text, scale in parts:
            s = max(10, int(size * scale))
            laid += [(line, s) for line in wrap(text, style, s, box_w)]
        if size <= 14 or (sum(s * 1.5 for _, s in laid) <= box_h
                          and all(width(t, style, s) <= box_w for t, s in laid)):
            return laid
        size = int(size * 0.93)


def text_block(img, box, parts, style, fill, largest, shadow=None, align="centre"):
    draw = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    laid = fit(parts, style, x1 - x0, y1 - y0, largest)
    y = y0 + ((y1 - y0) - sum(s * 1.5 for _, s in laid)) / 2
    x = (x0 + x1) / 2 if align == "centre" else x0
    for text, s in laid:
        write(draw, x, y + s * 1.12, text, style, s, fill, align, shadow)
        y += s * 1.5


# --- Surfaces ---------------------------------------------------------------

def gradient(size, top, bottom, angle=0):
    ramp = Image.linear_gradient("L")
    if angle:
        ramp = ramp.rotate(angle, resample=Image.Resampling.BICUBIC, expand=False, fillcolor=128)
    ramp = ramp.resize(size, Image.Resampling.BICUBIC)
    return Image.composite(Image.new("RGB", size, bottom), Image.new("RGB", size, top), ramp)


def glow(size, centre, radius, inner, base):
    ramp = ImageChops.invert(Image.radial_gradient("L")).resize((radius * 2, radius * 2))
    mask = Image.new("L", size, 0)
    mask.paste(ramp, (centre[0] - radius, centre[1] - radius))
    return Image.composite(Image.new("RGB", size, inner), base, mask)


def grain(img, rng, amount, cell=1):
    """Sensor noise. Pillow's own effect_noise cannot be seeded."""
    w, h = max(1, img.width // cell), max(1, img.height // cell)
    noise = Image.frombytes("L", (w, h), rng.randbytes(w * h)).resize(img.size, Image.Resampling.BILINEAR)
    return Image.blend(img, Image.merge("RGB", (noise,) * 3), amount)


def blobs(size, rng, colours, count, blur):
    small = (size[0] // 8, size[1] // 8)
    img = Image.new("RGB", small, colours[0])
    d = ImageDraw.Draw(img)
    for _ in range(count):
        r = rng.randint(small[0] // 12, small[0] // 3)
        x, y = rng.randint(0, small[0]), rng.randint(0, small[1])
        d.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice(colours))
    return img.filter(ImageFilter.GaussianBlur(blur)).resize(size, Image.Resampling.BICUBIC)


# --- Simple shapes ----------------------------------------------------------

def flower(d, x, y, r, petal, heart, petals=6, turn=0.0):
    for i in range(petals):
        a = turn + 2 * math.pi * i / petals
        px, py, pr = x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.6, r * 0.42
        d.ellipse((px - pr, py - pr, px + pr, py + pr), fill=petal)
    d.ellipse((x - r * 0.32, y - r * 0.32, x + r * 0.32, y + r * 0.32), fill=heart)


def star(d, x, y, r, fill, points=5):
    pts = []
    for i in range(points * 2):
        rr = r if i % 2 == 0 else r * 0.45
        a = math.pi * i / points - math.pi / 2
        pts.append((x + math.cos(a) * rr, y + math.sin(a) * rr))
    d.polygon(pts, fill=fill)


def heart(d, x, y, r, fill):
    d.pieslice((x - r, y - r * 0.8, x, y + r * 0.2), 180, 360, fill=fill)
    d.pieslice((x, y - r * 0.8, x + r, y + r * 0.2), 180, 360, fill=fill)
    d.polygon([(x - r, y - r * 0.32), (x + r, y - r * 0.32), (x, y + r)], fill=fill)


def lamp(d, x, y, r):
    d.ellipse((x - r * 0.22, y - r * 1.1, x + r * 0.22, y - r * 0.2), fill=(255, 200, 60))
    d.ellipse((x - r * 0.1, y - r * 0.75, x + r * 0.1, y - r * 0.25), fill=(255, 250, 210))
    d.chord((x - r, y - r * 0.8, x + r, y + r * 0.7), 0, 180, fill=(170, 78, 36))


def cup(d, x, y, r):
    d.arc((x + r * 0.5, y - r * 0.4, x + r * 1.4, y + r * 0.5), 270, 90, fill=(255, 255, 255), width=int(r * 0.15))
    d.rounded_rectangle((x - r, y - r * 0.6, x + r, y + r * 0.8), int(r * 0.4), fill=(255, 255, 255))
    d.ellipse((x - r, y - r * 0.85, x + r, y - r * 0.35), fill=(110, 62, 34))


def crescent(img, x, y, r, fill):
    mask = Image.new("L", img.size, 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    d.ellipse((x - r * 0.45, y - r * 1.1, x + r * 1.45, y + r * 0.8), fill=0)
    img.paste(fill, mask=mask)


def decorate(img, rng, motif, accent):
    """Shapes around the edges, so that the middle stays free for the words."""
    d = ImageDraw.Draw(img)
    w, h = img.size
    u = min(w, h) // 12
    bright = [accent, (255, 99, 110), (255, 196, 60), (80, 190, 140), (90, 140, 240), (200, 110, 220)]

    def edge(n):
        for _ in range(n):
            y = rng.choice((rng.uniform(0.02, 0.16), rng.uniform(0.84, 0.98)))
            yield rng.uniform(0.03, 0.97) * w, y * h

    def row(n, y):
        return [(w * (i + 0.5) / n, y) for i in range(n)]

    if motif == "flowers":
        for x, y in edge(rng.randint(8, 16)):
            flower(d, x, y, u * rng.uniform(0.6, 1.3), rng.choice(bright), (255, 226, 90), rng.randint(5, 8), rng.random())
    elif motif == "petals":
        for r, colour in zip((0.98, 0.9, 0.82), rng.sample(bright, 3)):
            n = rng.randint(14, 22)
            for i in range(n):
                a = 2 * math.pi * i / n
                flower(d, w / 2 + math.cos(a) * w * r / 2, h / 2 + math.sin(a) * h * r / 2, u * 0.6, colour, (255, 235, 130))
    elif motif == "sun":
        x, y, r = rng.uniform(0.2, 0.8) * w, h * 0.13, u * rng.uniform(1.0, 1.6)
        for i in range(16):
            a = math.pi * i / 8
            d.line((x, y, x + math.cos(a) * r * 1.8, y + math.sin(a) * r * 1.8), fill=(255, 214, 90), width=max(3, u // 9))
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 196, 40))
    elif motif == "cup":
        x = rng.uniform(0.25, 0.75) * w
        cup(d, x, h * 0.87, u * 1.2)
        for i in (-1, 0, 1):
            d.arc((x + i * u * 0.6 - u * 0.2, h * 0.87 - u * 2.4, x + i * u * 0.6 + u * 0.2, h * 0.87 - u * 1.2), 90, 270, fill=(255, 255, 255), width=max(3, u // 10))
    elif motif in ("moon", "crescent"):
        x, y = rng.uniform(0.2, 0.8) * w, h * 0.13
        if motif == "crescent":
            crescent(img, int(x), int(y), int(u * 1.3), (255, 236, 170))
        else:
            d.ellipse((x - u * 1.2, y - u * 1.2, x + u * 1.2, y + u * 1.2), fill=(255, 246, 214))
        for sx, sy in edge(rng.randint(12, 26)):
            star(d, sx, sy, u * rng.uniform(0.12, 0.3), (255, 240, 180))
    elif motif == "lamps":
        for x, y in row(rng.randint(4, 7), h * 0.91):
            lamp(d, x, y, u * 0.8)
        for x, y in edge(14):
            d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(255, 220, 110))
    elif motif == "sparks":
        for x, y in edge(rng.randint(6, 9)):
            r, colour = u * rng.uniform(0.8, 1.8), rng.choice(bright)
            for i in range(14):
                a = math.pi * i / 7
                d.line((x + math.cos(a) * r * 0.3, y + math.sin(a) * r * 0.3, x + math.cos(a) * r, y + math.sin(a) * r), fill=colour, width=max(2, u // 14))
    elif motif == "colours":
        for x, y in edge(rng.randint(22, 34)):
            r = u * rng.uniform(0.3, 1.5)
            d.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice(bright))
    elif motif == "tricolour":
        band = int(h * rng.uniform(0.08, 0.13))
        d.rectangle((0, 0, w, band), fill=(255, 153, 51))
        d.rectangle((0, h - band, w, h), fill=(19, 136, 8))
    elif motif == "kites":
        for x, y in edge(rng.randint(5, 8)):
            r = u * rng.uniform(0.7, 1.3)
            d.polygon([(x, y - r), (x + r * 0.8, y), (x, y + r), (x - r * 0.8, y)], fill=rng.choice(bright))
            d.line((x, y + r, x + r * 0.5, y + r * 2), fill=(90, 90, 90), width=3)
    elif motif == "tree":
        x, y = w * rng.choice((0.15, 0.85)), h * 0.97
        for i in range(3):
            r = u * (1.9 - i * 0.45)
            top = y - u * (1.6 + i * 1.1)
            d.polygon([(x - r, top + u * 1.5), (x + r, top + u * 1.5), (x, top)], fill=(24, 120, 66))
        for sx, sy in edge(34):
            d.ellipse((sx - 6, sy - 6, sx + 6, sy + 6), fill=(255, 255, 255))
    elif motif == "fire":
        x, y = w / 2, h * 0.97
        for r, colour in ((2.2, (230, 70, 30)), (1.5, (255, 150, 40)), (0.8, (255, 230, 120))):
            d.polygon([(x - u * r * 0.6, y), (x + u * r * 0.6, y), (x + u * r * 0.25, y - u * r * 0.8), (x, y - u * r * 1.3), (x - u * r * 0.3, y - u * r * 0.7)], fill=colour)
    elif motif == "pot":
        x, y = w / 2, h * 0.9
        d.ellipse((x - u * 1.4, y - u, x + u * 1.4, y + u), fill=(176, 84, 40))
        d.rectangle((x - u * 0.8, y - u * 1.3, x + u * 0.8, y - u * 0.8), fill=(196, 104, 56))
        for i in range(-3, 4):
            d.ellipse((x + i * u * 0.25 - u * 0.2, y - u * 1.6, x + i * u * 0.25 + u * 0.2, y - u * 1.2), fill=(255, 252, 240))
    elif motif in ("leaves", "wheat"):
        colour = (46, 140, 66) if motif == "leaves" else (222, 170, 50)
        for y in (h * 0.05, h * 0.95):
            for x, _ in row(rng.randint(12, 18), 0):
                r = u * rng.uniform(0.4, 0.7)
                d.ellipse((x - r * 0.4, y - r, x + r * 0.4, y + r), fill=colour)
    elif motif == "eggs":
        for x, y in row(rng.randint(5, 7), h * 0.92):
            d.ellipse((x - u * 0.5, y - u * 0.7, x + u * 0.5, y + u * 0.7), fill=rng.choice(bright))
            d.line((x - u * 0.45, y, x + u * 0.45, y), fill=(255, 255, 255), width=max(3, u // 8))
    elif motif == "hearts":
        for x, y in edge(rng.randint(10, 18)):
            heart(d, x, y, u * rng.uniform(0.3, 0.9), rng.choice(bright[:3]))
    elif motif == "thread":
        y = h * 0.88
        d.line((0, y, w, y), fill=(200, 40, 50), width=max(6, u // 4))
        flower(d, w / 2, y, u * 1.2, (255, 190, 50), (200, 40, 50), 10)
    elif motif == "coins":
        for x, y in edge(rng.randint(12, 20)):
            r = u * rng.uniform(0.4, 0.7)
            d.ellipse((x - r, y - r, x + r, y + r), fill=(240, 186, 50), outline=(176, 120, 20), width=max(3, u // 10))
    elif motif == "sunwater":
        d.pieslice((w / 2 - u * 1.6, h * 0.88 - u * 1.6, w / 2 + u * 1.6, h * 0.88 + u * 1.6), 180, 360, fill=(255, 140, 40))
        d.rectangle((0, h * 0.88, w, h), fill=(60, 120, 170))
    elif motif == "balloons":
        for x, y in edge(rng.randint(7, 12)):
            r = u * rng.uniform(0.6, 1.1)
            d.line((x, y + r, x, y + r * 2.4), fill=(120, 120, 120), width=2)
            d.ellipse((x - r * 0.8, y - r, x + r * 0.8, y + r), fill=rng.choice(bright))
    elif motif == "cake":
        x, y = w / 2, h * 0.93
        d.rounded_rectangle((x - u * 2, y - u, x + u * 2, y + u * 0.6), 12, fill=(255, 170, 190))
        d.rounded_rectangle((x - u * 2, y - u, x + u * 2, y - u * 0.55), 12, fill=(255, 250, 240))
        for i in range(-2, 3):
            d.rectangle((x + i * u * 0.7 - 5, y - u * 1.6, x + i * u * 0.7 + 5, y - u), fill=(90, 140, 240))
            d.ellipse((x + i * u * 0.7 - 8, y - u * 1.9, x + i * u * 0.7 + 8, y - u * 1.55), fill=(255, 190, 40))
    elif motif == "marks":
        write(d, w * 0.08, h * 0.2, "“", "serif", u * 4, accent)
        d.line((w * 0.35, h * 0.88, w * 0.65, h * 0.88), fill=accent, width=max(3, u // 12))
    else:
        raise ValueError(motif)


# --- The kinds of image -----------------------------------------------------

CARD_SIZES = [(1080, 1080), (1080, 1350), (720, 1280), (1080, 1440), (960, 1280), (1280, 960), (800, 800), (900, 1600)]


def card(rng, parts, motif):
    """A designed card: a forward of any kind."""
    size = rng.choice(CARD_SIZES)
    w, h = size
    top, bottom, ink, accent = rng.choice(PALETTES)
    kind = rng.choice(("gradient", "gradient", "blobs", "scene", "glow"))
    shadow = None
    if kind == "gradient":
        img = gradient(size, top, bottom, rng.choice((0, 0, 90, 180)))
    elif kind == "blobs":
        img = Image.blend(blobs(size, rng, [top, bottom, top], 14, 6), Image.new("RGB", size, top), 0.35)
    elif kind == "glow":
        img = glow(size, (w // 2, int(h * rng.uniform(0.2, 0.8))), int(max(size) * 0.7), top, Image.new("RGB", size, bottom))
    else:
        img = scene(rng, size, rng.choice(SCENES[:-1])).filter(ImageFilter.GaussianBlur(3))
        img = ImageEnhance.Brightness(img).enhance(0.62)
        ink, shadow = (255, 255, 255), (0, 0, 0)
    decorate(img, rng, motif, accent)
    box = [int(w * 0.09), int(h * 0.24), int(w * 0.91), int(h * 0.76)]
    if rng.random() < 0.3:
        panel = Image.new("RGB", size, (255, 253, 245))
        mask = Image.new("L", size, 0)
        ImageDraw.Draw(mask).rounded_rectangle((box[0] - w * 0.04, box[1] - h * 0.02, box[2] + w * 0.04, box[3] + h * 0.02), 40, fill=215)
        img = Image.composite(panel, img, mask)
        ink, shadow = rng.choice(((110, 20, 40), (20, 50, 110), (20, 90, 50))), None
    elif kind != "scene":
        # Keep the words readable on any part of the background.
        light = sum(img.resize((1, 1)).getpixel((0, 0))) > 380
        ink = (16, 30, 80) if light and sum(ink) > 380 else ink
        shadow = None if light else (0, 0, 0)
        if not light and sum(ink) < 380:
            ink = (255, 246, 214)
    if rng.random() < 0.3:
        m = int(min(size) * 0.025)
        ImageDraw.Draw(img).rectangle((m, m, w - m, h - m), outline=accent, width=max(4, m // 3))
    text_block(img, box, parts, rng.choice(CARD_STYLES), ink, int(min(size) * rng.uniform(0.12, 0.17)), shadow)
    return img


def paper(rng, title, rows, look="paper", photographed=False):
    """A bill, report, letter or notice."""
    w, h = {"ticket": (1400, 760), "card": (1200, 700), "invite": (1080, 1440), "sober": (1080, 1080)}.get(look, (1240, 1600))
    tint = {"invite": (250, 236, 214), "sober": (238, 238, 236), "ticket": (246, 243, 232)}.get(look, rng.choice(((255, 255, 255), (252, 250, 242), (248, 250, 252))))
    ink = {"invite": (130, 24, 40), "sober": (40, 40, 40)}.get(look, (28, 30, 36))
    img = Image.new("RGB", (w, h), tint)
    d = ImageDraw.Draw(img)
    if look in ("invite", "sober"):
        for m in (24, 38):
            d.rectangle((m, m, w - m, h - m), outline=ink, width=3)
        text_block(img, (90, 100, w - 90, h - 100), [(title, 1.0)] + [(r, 0.55) for r in rows], "serif", ink, 92)
    else:
        head = rng.choice(((30, 70, 130), (120, 30, 40), (30, 100, 70), (50, 50, 56)))
        size = 58
        while width(title, "bold", size) > w - 160:
            size -= 2
        write(d, 80, 120, title, "bold", size, head)
        d.line((80, 150, w - 80, 150), fill=head, width=4)
        step = min(110, (h - 230) // max(1, len(rows)))
        y = 150 + step * 0.75
        for text in rows:
            cells = re.split(r" {3,}", text)
            size = min(40, int(step * 0.5))
            while width("  ".join(cells), "plain", size) > w - 180:
                size -= 2
            for i, cell in enumerate(cells):
                if i == 0:
                    write(d, 80, y, cell, "plain", size, ink)
                elif i == len(cells) - 1:
                    write(d, w - 80, y, cell, "plain", size, ink, "right")
                else:
                    write(d, w * (0.2 + 0.32 * i), y, cell, "plain", size, ink)
            if len(cells) > 1:
                d.line((80, y + step * 0.3, w - 80, y + step * 0.3), fill=(205, 208, 214), width=2)
            y += step
        if look == "ticket":
            for yy in range(0, h, 26):
                d.line((w * 0.79, yy, w * 0.79, yy + 13), fill=(150, 150, 150), width=3)
            code_block(d, rng, w - 235, h - 250, 170)
    img = grain(img, rng, 0.03)
    if photographed:
        desk = grain(Image.new("RGB", (2592, 1944), rng.choice(((120, 84, 56), (90, 96, 104), (156, 130, 100)))), rng, 0.12, 3)
        img.thumbnail((2200, 1740))
        turned = img.convert("RGBA").rotate(rng.uniform(-5, 5), resample=Image.Resampling.BICUBIC, expand=True)
        desk.paste(turned.convert("RGB"), ((desk.width - turned.width) // 2, (desk.height - turned.height) // 2), turned.getchannel("A"))
        img = shade(desk, rng)
    return img


def code_block(d, rng, x, y, side):
    """Looks like a square code from far away. It holds nothing."""
    n = 17
    c = side / n
    for i in range(n):
        for j in range(n):
            if rng.random() < 0.5:
                d.rectangle((x + i * c, y + j * c, x + (i + 1) * c, y + (j + 1) * c), fill=(20, 20, 20))


def id_card(rng, title, rows):
    """A plain card with a grey outline instead of a face, and SPECIMEN across it."""
    w, h = 1200, 760
    img = gradient((w, h), rng.choice(((236, 244, 255), (255, 246, 230), (234, 250, 240))), (255, 255, 255))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((8, 8, w - 8, h - 8), 36, outline=(120, 130, 150), width=5)
    write(d, w / 2, 105, title, "bold", 52, (30, 50, 90), "centre")
    d.rectangle((70, 180, 330, 510), fill=(214, 219, 226))
    d.ellipse((145, 230, 255, 350), fill=(170, 178, 190))
    d.pieslice((105, 370, 295, 650), 180, 360, fill=(170, 178, 190))
    for i, text in enumerate(rows):
        style, size = "bold" if i in (0, len(rows) - 1) else "plain", 44
        while width(text, style, size) > w - 440:
            size -= 2
        write(d, 380, 235 + i * 105, text, style, size, (30, 32, 40))
    mark = Image.new("L", (w, h), 0)
    write(ImageDraw.Draw(mark), w / 2, h / 2 + 60, "SPECIMEN", "bold", 190, 120, "centre")
    img.paste((205, 40, 40), mask=mark.rotate(24, resample=Image.Resampling.BICUBIC))
    return grain(img, rng, 0.03)


def screen(rng, kind, title, rows):
    """A phone screenshot."""
    w, h = rng.choice(((1080, 2340), (1080, 2400), (720, 1600)))
    k = w / 1080
    dark = rng.random() < 0.35
    back, ink, soft = ((18, 20, 24), (236, 238, 240), (44, 48, 56)) if dark else ((248, 249, 251), (28, 30, 34), (228, 231, 236))
    img = Image.new("RGB", (w, h), back)
    d = ImageDraw.Draw(img)

    def t(x, y, text, style, size, fill, align="left"):
        size = int(size * k)
        while width(text, style, size) > w * 0.84:
            size -= 1
        write(d, x * k, y * k, text, style, size, fill, align)

    t(50, 64, f"{rng.randint(6, 22)}:{rng.randint(10, 59)}", "bold", 34, ink)
    d.rounded_rectangle((w - 110 * k, 36 * k, w - 50 * k, 64 * k), 6, outline=ink, width=3)
    d.rectangle((w - 106 * k, 40 * k, w - rng.randint(60, 90) * k, 60 * k), fill=ink)
    accent = rng.choice(((40, 110, 220), (20, 130, 90), (160, 70, 190), (210, 90, 40)))
    if kind == "chat":
        d.rectangle((0, 100 * k, w, 240 * k), fill=accent)
        t(150, 190, title, "bold", 46, (255, 255, 255))
        d.ellipse((40 * k, 125 * k, 130 * k, 215 * k), fill=(230, 230, 230))
        y = 340
        for i, text in enumerate(rows):
            size = int(40 * k)
            lines = wrap(text, "plain", size, w * 0.62)
            bw = max(width(x, "plain", size) for x in lines) + 60 * k
            bh = len(lines) * 62 * k + 40 * k
            x0 = 40 * k if i % 2 == 0 else w - 40 * k - bw
            d.rounded_rectangle((x0, y * k, x0 + bw, y * k + bh), 26 * k, fill=soft if i % 2 == 0 else tuple((a + b) // 2 for a, b in zip(accent, back)))
            for j, line in enumerate(lines):
                write(d, x0 + 30 * k, (y + 62 + j * 62) * k, line, "plain", size, ink if i % 2 == 0 or dark else (0, 0, 0))
            y += bh / k + 40
    elif kind in ("payment", "booking"):
        d.ellipse((w / 2 - 110 * k, 330 * k, w / 2 + 110 * k, 550 * k), fill=(30, 160, 90))
        d.line([(w / 2 - 50 * k, 445 * k), (w / 2 - 12 * k, 485 * k), (w / 2 + 55 * k, 400 * k)], fill=(255, 255, 255), width=int(18 * k), joint="curve")
        t(540, 680, title, "bold", 60, ink, "centre")
        for i, text in enumerate(rows):
            t(540, 810 + i * 105, text, "bold" if i == 0 else "plain", 64 if i == 0 else 42, ink, "centre")
    else:
        t(60, 250, title, "bold", 72, ink)
        for i, text in enumerate(rows):
            y = 340 + i * 190
            d.rounded_rectangle((40 * k, y * k, w - 40 * k, (y + 160) * k), 28 * k, fill=soft)
            d.ellipse((75 * k, (y + 45) * k, 145 * k, (y + 115) * k), fill=accent)
            t(180, y + 95, text, "plain", 42, ink)
    d.rounded_rectangle((w / 2 - 160 * k, h - 30 * k, w / 2 + 160 * k, h - 20 * k), 5, fill=ink)
    return img


# --- Plain pictures ---------------------------------------------------------

SCENES = ("hills", "sea", "field", "city", "road", "plate", "trees", "night", "window", "temple")


def shade(img, rng):
    """Uneven light and noise, so that a drawn picture is not perfectly flat."""
    small = (img.width // 16, img.height // 16)
    ramp = ImageChops.invert(Image.radial_gradient("L")).point(lambda v: min(255, 120 + v)).resize(small)
    img = ImageChops.multiply(img, Image.merge("RGB", (ramp,) * 3).resize(img.size, Image.Resampling.BICUBIC))
    return grain(img, rng, rng.uniform(0.04, 0.09))


def ridge(rng, w, base, height, steps=8):
    """A smooth-looking skyline from a few summed waves."""
    waves = [(rng.uniform(0.5, 4), rng.uniform(0, 6.3), rng.uniform(0.2, 1)) for _ in range(5)]
    total = sum(a for *_, a in waves)
    return [(x, base - height * sum(a * math.sin(f * x / w * 6.3 + p) for f, p, a in waves) / total) for x in range(0, w + steps, steps)]


def scene(rng, size, name):
    w, h = size
    sky = rng.choice((((120, 176, 226), (222, 236, 244)), ((250, 190, 120), (255, 230, 190)), ((160, 190, 210), (226, 226, 220)), ((90, 110, 170), (246, 170, 140))))
    img = gradient(size, *sky)
    d = ImageDraw.Draw(img)
    horizon = int(h * rng.uniform(0.42, 0.62))

    def clouds():
        for _ in range(rng.randint(2, 6)):
            x, y, r = rng.randint(0, w), rng.randint(0, horizon // 2 + 1), w * rng.uniform(0.03, 0.07)
            for i in range(4):
                d.ellipse((x + i * r, y - r * rng.uniform(0.3, 0.8), x + (i + 1.8) * r, y + r * 0.6), fill=(246, 246, 248))

    if name == "hills":
        clouds()
        for i in range(4):
            c = 1 - i * 0.2
            colour = (int(130 * c), int(160 * c), int(150 * c))
            d.polygon(ridge(rng, w, horizon + h * 0.1 * i, h * 0.14) + [(w, h), (0, h)], fill=colour)
    elif name == "sea":
        clouds()
        img.paste(gradient((w, h - horizon), (90, 150, 180), (24, 70, 110)), (0, horizon))
        for _ in range(140):
            x, y = rng.randint(0, w), rng.randint(horizon, h)
            n = w * rng.uniform(0.01, 0.06)
            d.line((x, y, x + n, y), fill=(190, 216, 226), width=max(1, h // 500))
        d.polygon(ridge(rng, w, h * 0.92, h * 0.03) + [(w, h), (0, h)], fill=(216, 192, 150))
    elif name == "field":
        clouds()
        img.paste(gradient((w, h - horizon), (150, 176, 80), (70, 110, 40)), (0, horizon))
        for i in range(-14, 15):
            d.line((w / 2 + i * w * 0.02, horizon, w / 2 + i * w * 0.16, h), fill=(100, 130, 54), width=max(2, w // 300))
    elif name == "city":
        x = 0
        while x < w:
            bw, top = int(w * rng.uniform(0.06, 0.14)), int(horizon - h * rng.uniform(0, 0.3))
            tone = rng.randint(110, 190)
            d.rectangle((x, top, x + bw, h), fill=(tone, tone - 8, tone - 18))
            for wy in range(top + h // 40, h, h // 22):
                for wx in range(x + bw // 8, x + bw - bw // 8, max(8, bw // 5)):
                    d.rectangle((wx, wy, wx + bw // 11, wy + h // 50), fill=rng.choice(((70, 84, 104), (250, 226, 150), (90, 104, 120))))
            x += bw
    elif name == "road":
        clouds()
        d.rectangle((0, horizon, w, h), fill=(120, 140, 84))
        d.polygon([(w * 0.47, horizon), (w * 0.53, horizon), (w * 0.95, h), (w * 0.05, h)], fill=(84, 86, 92))
        for i in range(7):
            a, b = (i / 7) ** 2, ((i + 0.5) / 7) ** 2
            ya, yb = horizon + (h - horizon) * a, horizon + (h - horizon) * b
            d.polygon([(w / 2 - w * 0.012 * a, ya), (w / 2 + w * 0.012 * a, ya), (w / 2 + w * 0.012 * b, yb), (w / 2 - w * 0.012 * b, yb)], fill=(236, 232, 210))
        for i in range(5):
            x, y, r = w * rng.uniform(0, 0.3) if i % 2 else w * rng.uniform(0.7, 1), horizon, w * rng.uniform(0.03, 0.08)
            d.rectangle((x - r * 0.1, y - r, x + r * 0.1, y + r * 0.4), fill=(90, 66, 44))
            d.ellipse((x - r, y - r * 2.2, x + r, y - r * 0.5), fill=(56, 104, 54))
    elif name == "plate":
        img = gradient(size, (150, 104, 70), (112, 74, 48))
        d = ImageDraw.Draw(img)
        x, y, r = w * rng.uniform(0.42, 0.58), h * rng.uniform(0.45, 0.55), min(w, h) * rng.uniform(0.34, 0.42)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(208, 212, 216), outline=(150, 154, 160), width=max(3, w // 200))
        d.ellipse((x - r * 0.4, y - r * 0.2, x + r * 0.4, y + r * 0.6), fill=(246, 244, 232))
        for i in range(rng.randint(3, 5)):
            a, br = math.pi * (1.05 + i * 0.24), r * 0.21
            bx, by = x + math.cos(a) * r * 0.66, y + math.sin(a) * r * 0.66
            d.ellipse((bx - br, by - br, bx + br, by + br), fill=(180, 184, 190))
            d.ellipse((bx - br * 0.8, by - br * 0.8, bx + br * 0.8, by + br * 0.8), fill=rng.choice(((206, 120, 40), (96, 130, 50), (240, 232, 210), (170, 50, 30))))
    elif name == "trees":
        d.rectangle((0, horizon, w, h), fill=(96, 122, 64))
        for _ in range(rng.randint(14, 26)):
            x, y, r = rng.uniform(0, w), horizon + rng.uniform(-0.02, 0.3) * h, w * rng.uniform(0.04, 0.1)
            d.rectangle((x - r * 0.12, y - r, x + r * 0.12, y + r * 0.6), fill=(86, 62, 42))
            g = rng.randint(80, 140)
            for _ in range(6):
                ox, oy, rr = rng.uniform(-0.7, 0.7) * r, rng.uniform(-1.8, -0.7) * r, r * rng.uniform(0.4, 0.8)
                d.ellipse((x + ox - rr, y + oy - rr, x + ox + rr, y + oy + rr), fill=(g // 2, g, g // 3))
    elif name == "night":
        img = gradient(size, (12, 16, 36), (44, 40, 70))
        d = ImageDraw.Draw(img)
        for _ in range(rng.randint(40, 80)):
            x, y, r = rng.uniform(0, w), rng.uniform(0.35, 0.95) * h, w * rng.uniform(0.004, 0.028)
            d.ellipse((x - r, y - r, x + r, y + r), fill=rng.choice(((250, 206, 110), (240, 120, 80), (150, 190, 240), (250, 240, 210))))
        img = img.resize((w // 4, h // 4)).filter(ImageFilter.GaussianBlur(3)).resize(size, Image.Resampling.BICUBIC)
    elif name == "window":
        view = img.copy()
        img = Image.new("RGB", size, rng.choice(((206, 190, 164), (180, 196, 190), (214, 204, 196))))
        d = ImageDraw.Draw(img)
        box = (int(w * 0.2), int(h * 0.12), int(w * 0.8), int(h * 0.7))
        img.paste(view.resize((box[2] - box[0], box[3] - box[1])), box[:2])
        for x in (box[0], (box[0] + box[2]) // 2, box[2]):
            d.line((x, box[1], x, box[3]), fill=(110, 78, 50), width=w // 50)
        for y in (box[1], box[3]):
            d.line((box[0], y, box[2], y), fill=(110, 78, 50), width=w // 50)
        for i in range(rng.randint(2, 4)):
            x, y, r = w * (0.3 + 0.18 * i), box[3], w * 0.035
            d.polygon([(x - r, y - r * 1.6), (x + r, y - r * 1.6), (x + r * 0.7, y), (x - r * 0.7, y)], fill=(170, 86, 50))
            for a in range(7):
                d.line((x, y - r * 1.6, x + math.cos(a * 0.5 + 0.05) * r * 1.8, y - r * 1.6 - math.sin(a * 0.5 + 0.05) * r * 2), fill=(60, 120, 60), width=max(3, w // 160))
    elif name == "temple":
        # A building only: steps, walls and stacked roofs. No sign of any faith.
        clouds()
        d.rectangle((0, horizon + h * 0.12, w, h), fill=(170, 150, 120))
        x, tone = w * rng.uniform(0.4, 0.6), rng.choice(((214, 170, 120), (200, 186, 170), (190, 120, 90)))
        for i in range(9):
            r = w * 0.17 * (1 - i * 0.09)
            y = horizon - h * 0.04 * i
            d.rectangle((x - r, y - h * 0.036, x + r, y), fill=tuple(int(c * (1 - 0.03 * (i % 2) * 3)) for c in tone))
        d.rectangle((x - w * 0.2, horizon, x + w * 0.2, horizon + h * 0.14), fill=tone)
        d.rectangle((x - w * 0.04, horizon + h * 0.03, x + w * 0.04, horizon + h * 0.14), fill=(70, 46, 36))
        for i in range(4):
            d.rectangle((x - w * (0.2 + 0.03 * i), horizon + h * (0.14 + 0.02 * i), x + w * (0.2 + 0.03 * i), horizon + h * (0.16 + 0.02 * i)), fill=tuple(int(c * (0.9 - i * 0.06)) for c in tone))
    else:
        raise ValueError(name)
    return shade(img, rng)
