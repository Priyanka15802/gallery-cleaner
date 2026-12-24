"""Draws the small set of images that the repeat tests use.

Run from this folder: python3 make_fixtures.py
Needs Pillow and the DejaVu fonts. Everything is drawn here, nothing is copied.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).parent / "fixtures"
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def card(lines, sky=("#ffd27a", "#d9486e"), sun=(620, 160)):
    image = Image.new("RGB", (1, 2))
    image.putpixel((0, 0), tuple(bytes.fromhex(sky[0][1:])))
    image.putpixel((0, 1), tuple(bytes.fromhex(sky[1][1:])))
    image = image.resize((1080, 1350), Image.BICUBIC)
    draw = ImageDraw.Draw(image)
    x, y = sun
    draw.ellipse((x, y, x + 300, y + 300), fill="#fff3c4")
    for left in range(-100, 1080, 260):
        draw.ellipse((left, 1100, left + 420, 1500), fill="#2f6b4f")
    image = image.filter(ImageFilter.GaussianBlur(2))
    draw = ImageDraw.Draw(image)
    for row, line in enumerate(lines):
        font = ImageFont.truetype(FONT, 96 if row == 0 else 54)
        draw.text((90, 520 + row * 110), line, font=font, fill="white")
    return image


def save(image, name, quality, width=None):
    if width:
        height = round(image.height * width / image.width)
        image = image.resize((width, height), Image.LANCZOS)
    image.save(OUT / name, quality=quality)


OUT.mkdir(exist_ok=True)
morning = card(["Good morning", "Every sunrise brings", "a new hope"])
save(morning, "morning.jpg", 88)
save(morning, "morning_compressed.jpg", 30)
save(morning, "morning_800.jpg", 60, width=800)
save(morning, "morning_320.jpg", 60, width=320)
twice = Image.open(OUT / "morning_compressed.jpg")
save(twice, "morning_forwarded_twice.jpg", 50, width=541)

# The same background with other words is another card, not a copy.
other_words = card(["Good morning", "Trust yourself and", "smile today"])
save(other_words, "morning_other_words.jpg", 88)
save(morning.crop((0, 0, 1080, 1080)), "morning_cropped.jpg", 88)
night = card(["Good night", "Sweet dreams"], ("#1b2350", "#5a3f86"), (160, 120))
save(night, "night.jpg", 80)
