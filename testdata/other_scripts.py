#!/usr/bin/env python3
"""Draws screenshots and photographed papers in scripts that Android's reader
does not know, to see what it makes of them. See README.md.

    python3 testdata/other_scripts.py <folder>

Needs the package fonts-noto-core. The names say what each image is:
<kind>-<script>-<number>.jpg. All words are invented.
"""

import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import art

FONTS = Path("/usr/share/fonts/truetype/noto")

# font, a name, three lines of a chat, a payment, three lines of a paper
SCRIPTS = {
    "tamil": ("NotoSansTamil", "அம்மா", ["நாளை மாலை வீட்டுக்கு வா", "மருந்து வாங்க மறக்காதே", "சரி அம்மா"],
              "பணம் அனுப்பப்பட்டது", ["வாடகை ஒப்பந்தம்", "வீட்டு உரிமையாளர் முருகன்", "முன்பணம் பெறப்பட்டது"]),
    "telugu": ("NotoSansTelugu", "అమ్మ", ["రేపు సాయంత్రం ఇంటికి రా", "మందులు తీసుకురావడం మర్చిపోకు", "సరే అమ్మా"],
               "డబ్బు పంపబడింది", ["అద్దె ఒప్పందం", "ఇంటి యజమాని రాజు", "అడ్వాన్స్ అందింది"]),
    "bengali": ("NotoSansBengali", "মা", ["কাল বিকেলে বাড়ি এসো", "ওষুধ আনতে ভুলো না", "ঠিক আছে মা"],
                "টাকা পাঠানো হয়েছে", ["ভাড়ার চুক্তিপত্র", "বাড়ির মালিক সুব্রত", "অগ্রিম টাকা পাওয়া গেছে"]),
    "gujarati": ("NotoSansGujarati", "મમ્મી", ["કાલે સાંજે ઘરે આવજે", "દવા લાવવાનું ભૂલતો નહીં", "સારું મમ્મી"],
                 "પૈસા મોકલાઈ ગયા", ["ભાડા કરાર", "મકાન માલિક રમેશભાઈ", "એડવાન્સ મળી ગયા છે"]),
    "kannada": ("NotoSansKannada", "ಅಮ್ಮ", ["ನಾಳೆ ಸಂಜೆ ಮನೆಗೆ ಬಾ", "ಔಷಧಿ ತರಲು ಮರೆಯಬೇಡ", "ಸರಿ ಅಮ್ಮ"],
                "ಹಣ ಕಳುಹಿಸಲಾಗಿದೆ", ["ಬಾಡಿಗೆ ಒಪ್ಪಂದ", "ಮನೆ ಮಾಲೀಕ ರಾಜು", "ಮುಂಗಡ ಸ್ವೀಕರಿಸಲಾಗಿದೆ"]),
    "malayalam": ("NotoSansMalayalam", "അമ്മ", ["നാളെ വൈകിട്ട് വീട്ടിൽ വരൂ", "മരുന്ന് വാങ്ങാൻ മറക്കരുത്", "ശരി അമ്മേ"],
                  "പണം അയച്ചു", ["വാടക കരാർ", "വീട്ടുടമ രാജൻ", "മുൻകൂർ തുക ലഭിച്ചു"]),
    "punjabi": ("NotoSansGurmukhi", "ਮੰਮੀ", ["ਕੱਲ੍ਹ ਸ਼ਾਮ ਨੂੰ ਘਰ ਆਈਂ", "ਦਵਾਈ ਲਿਆਉਣਾ ਨਾ ਭੁੱਲੀਂ", "ਠੀਕ ਹੈ ਮੰਮੀ"],
                "ਪੈਸੇ ਭੇਜੇ ਗਏ", ["ਕਿਰਾਏ ਦਾ ਇਕਰਾਰ", "ਮਕਾਨ ਮਾਲਕ ਗੁਰਪ੍ਰੀਤ", "ਪੇਸ਼ਗੀ ਮਿਲ ਗਈ ਹੈ"]),
    "urdu": ("NotoNastaliqUrdu", "امی", ["کل شام گھر آ جانا", "دوا لانا مت بھولنا", "ٹھیک ہے امی"],
             "رقم بھیج دی گئی", ["کرایہ نامہ", "مکان مالک سلیم", "پیشگی رقم مل گئی"]),
}
# Fine grain everywhere, as in a real photo.
SCENES = ("hills", "sea", "trees", "plate")


def font(name, size):
    return ImageFont.truetype(str(FONTS / f"{name}-Regular.ttf"), size, layout_engine=ImageFont.Layout.RAQM)


def screen(rng, scene):
    img = art.scene(rng, (1080, 2400), scene)
    art.write(ImageDraw.Draw(img), 50, 64, f"{rng.randint(6, 22)}:{rng.randint(10, 59)}", "bold", 34, (255, 255, 255))
    return img


def chat(rng, script, number):
    name, who, lines, _, _ = SCRIPTS[script]
    img = screen(rng, SCENES[number % len(SCENES)])
    d = ImageDraw.Draw(img)
    d.rectangle((0, 100, 1080, 230), fill=(20, 110, 90))
    d.text((150, 165), who, font=font(name, 46), fill=(255, 255, 255), anchor="lm")
    y = 1300
    for i, line in enumerate(lines):
        f = font(name, 40)
        wide = f.getlength(line) + 60
        x = 40 if i % 2 == 0 else 1040 - wide
        d.rounded_rectangle((x, y, x + wide, y + 110), 26, fill=(255, 255, 255) if i % 2 == 0 else (215, 250, 205))
        d.text((x + 30, y + 55), line, font=f, fill=(20, 20, 20), anchor="lm")
        y += 150
    return img


def payment(rng, script, number):
    name, who, _, paid, _ = SCRIPTS[script]
    img = screen(rng, SCENES[(number + 1) % len(SCENES)])
    d = ImageDraw.Draw(img)
    for y, text, size in ((900, paid, 64), (1040, who, 52)):
        d.text((540, y), text, font=font(name, size), fill=(255, 255, 255), anchor="mm", stroke_width=3, stroke_fill=(0, 0, 0))
    return img


def paper(rng, script, number):
    """A paper that fills about a fifth of the photo."""
    name, _, _, _, lines = SCRIPTS[script]
    img = art.scene(rng, (2592, 1944), SCENES[(number + 2) % len(SCENES)])
    sheet = Image.new("RGB", (900, 1100), (246, 244, 236))
    d = ImageDraw.Draw(sheet)
    for i, line in enumerate(lines):
        d.text((70, 150 + i * 150), line, font=font(name, 58 if i == 0 else 46), fill=(30, 30, 40), anchor="lm")
    turned = art.grain(sheet, rng, 0.05).convert("RGBA").rotate(rng.uniform(-4, 4), resample=Image.Resampling.BICUBIC, expand=True)
    img.paste(turned.convert("RGB"), (rng.randint(200, 1400), rng.randint(300, 700)), turned.getchannel("A"))
    return art.grain(img, rng, 0.05)


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    for script in SCRIPTS:
        for number in range(4):
            rng = random.Random(f"other-scripts:{script}:{number}")
            chat(rng, script, number).save(out / f"chat-{script}-{number}.jpg", quality=92)
            payment(rng, script, number).save(out / f"payment-{script}-{number}.jpg", quality=92)
            paper(rng, script, number).save(out / f"paper-{script}-{number}.jpg", quality=90)
    # Nothing is written on these, apart from the clock on the screenshots.
    for number in range(16):
        rng = random.Random(f"other-scripts:none:{number}")
        screen(rng, art.SCENES[number % len(art.SCENES)]).save(out / f"picture-none-{number}.jpg", quality=92)
        art.scene(rng, (2592, 1944), art.SCENES[number % len(art.SCENES)]).save(out / f"photo-none-{number}.jpg", quality=90)


if __name__ == "__main__":
    main()
