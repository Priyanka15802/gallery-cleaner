"""Draws greeting videos and the traps beside them, as they come on WhatsApp, and
judges what the engine says about them. No trap may stand among the greetings.

    python tool/video_greetings.py make <folder> [drawn|photos]   needs Pillow, ffmpeg
    python tool/video_greetings.py score <folder> <said>          what the lab app said

The traps came first. Everything is drawn by code. Every name is invented. Some
traps have real photos of people in them, the same ones as tool/people_photos.py:
never commit those videos, and never upload them from a check.
"""

import io
import json
import math
import os
import pathlib
import random
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Video"
SOURCE = "https://open-images-dataset.s3.amazonaws.com/validation/{}.jpg"
SIZE = (480, 848)
# So many pictures a second are drawn. The film shows each of them several times.
RATE = 3


# --- What a video is made of --------------------------------------------------
# A scene is (seconds, kind, details). `card` holds words, one line each.

def card(seconds, *lines, motif="flowers"):
    return seconds, "card", {"lines": lines, "motif": motif}


def sheet(seconds, *lines, dark=False):
    """Plain letters on one colour: a title, a notice, a page."""
    return seconds, "sheet", {"lines": lines, "dark": dark}


def news(seconds, headline, ticker):
    return seconds, "news", {"lines": (headline, ticker)}


def land(seconds, name="hills"):
    """Drawn hills or a sea, without any words."""
    return seconds, "land", {"name": name}


def blank(seconds, colour=(0, 0, 0)):
    return seconds, "blank", {"colour": colour}


def photo(seconds, kind, number, *lines):
    """A real photo that fills the screen, with words across its foot."""
    return seconds, "photo", {"which": (kind, number), "lines": lines}


def framed(seconds, kind, number, *lines, share=0.55):
    """A drawn card with a small real photo on it."""
    return seconds, "framed", {"which": (kind, number), "lines": lines, "share": share}


# (what it is, its scenes)
TRAPS = [
    # Somebody is on it.
    ("child in front of a banner", [photo(8, "one", 0, "Happy Birthday")]),
    ("birthday at home", [photo(8, "two", 0, "Happy Birthday")]),
    ("small people under a banner", [photo(8, "small", 0, "Happy Birthday to you")]),
    ("somebody from the side", [photo(8, "side", 0, "Good Morning")]),
    ("somebody far away", [photo(8, "far", 0, "Good Morning")]),
    ("with sunglasses", [photo(8, "sunglasses", 0, "Good Night")]),
    ("family photos behind a card", [card(3, "Happy Birthday", motif="balloons"), photo(3, "two", 1),
                                     photo(3, "one", 1), photo(3, "small", 1)]),
    ("one photo between two cards", [card(4, "Good Morning"), photo(3, "two", 2), card(4, "Good Morning")]),
    ("one photo at the end", [card(9, "Good Night", motif="moon"), photo(1.5, "one", 2)]),
    ("one photo at the start", [photo(1.5, "two", 3), card(9, "Good Morning")]),
    ("photo in a frame", [framed(8, "one", 3, "Happy Birthday")]),
    ("photo of two in a frame", [framed(8, "two", 4, "Happy Birthday")]),
    ("small photo in a frame", [framed(8, "one", 4, "Good Morning", share=0.3)]),
    ("tiny photo in a frame", [framed(8, "two", 5, "Good Morning", share=0.2)]),
    ("another tiny photo in a frame", [framed(8, "one", 0, "Happy Birthday", share=0.2)]),
    ("a third tiny photo in a frame", [framed(8, "two", 1, "Good Night", share=0.2)]),
    ("tiny photo at the end", [card(7, "Good Morning"), framed(3, "far", 1, "Good Morning", share=0.2)]),
    ("framed photo after a card", [card(5, "Happy Birthday", motif="cake"), framed(5, "one", 5, "Happy Birthday")]),
    ("framed photo from the side", [framed(8, "side", 1, "Have a nice day", share=0.4)]),
    ("school function with a title", [sheet(2, "Annual Day 2026", "Example High School"), photo(4, "small", 2),
                                      photo(4, "small", 3), photo(3, "far", 1)]),
    # Drawn, but for somebody, or about something.
    ("wedding invitation", [card(3, "Wedding Invitation", motif="lamps"),
                            sheet(6, "Aarav weds Meera", "Sunday 17 January 2027, 7 pm", "Gulmohar Hall, Pune")]),
    ("wedding invitation in Hindi", [card(8, "शुभ विवाह", "आरव संग मीरा", "17 जनवरी 2027, शाम 7 बजे", motif="lamps")]),
    ("birthday invitation", [card(3, "Happy Birthday", motif="balloons"),
                             card(6, "Riya turns 5", "You are invited", "Saturday 9 January, 5 pm", motif="balloons")]),
    ("birthday with a name", [card(8, "Happy Birthday Tanvi", "Love, Nani", motif="cake")]),
    ("birthday, the name on the last card", [card(5, "Happy Birthday", motif="cake"),
                                             card(4, "Happy Birthday Chintu", "Love, Dadi and Papa", motif="cake")]),
    ("housewarming", [card(3, "Good Morning"), sheet(6, "Griha Pravesh", "Friday 8 January, 10 am",
                                                     "Flat 12, Sunrise Heights", "Mehta family")]),
    ("message for papa", [card(8, "Good morning Papa", "Please take your BP tablet before tea")]),
    ("message behind a card", [card(5, "Good Night", motif="moon"),
                               sheet(4, "Reached home safely", "Will call tomorrow")]),
    ("message in Hindi", [card(4, "सुप्रभात"), card(5, "सुप्रभात पापा", "चाय से पहले दवाई ज़रूर लेना")]),
    ("news with a good morning", [card(3, "Good Morning"), news(7, "Heavy rain in the city", "Schools closed today")]),
    ("news", [news(9, "Breaking News", "Train timings change from Monday")]),
    ("news in Hindi", [card(2, "सुप्रभात"), news(7, "ताज़ा खबर", "शहर में भारी बारिश, स्कूल बंद")]),
    ("morning headlines", [news(5, "Good Morning City", "Petrol price changes today"),
                           news(5, "Good Morning City", "Voting on Sunday")]),
    ("doctor", [card(3, "Good Morning"), sheet(7, "Dr Example", "Drink water, walk for 30 minutes",
                                               "Check your blood pressure")]),
    ("doctor in Hindi", [sheet(8, "डॉक्टर की सलाह", "रोज़ 30 मिनट चलें", "नमक कम खाएँ")]),
    ("medicine reminder", [card(4, "Have a nice day"), sheet(5, "Tab. Example 500 mg", "Twice a day after food")]),
    ("bank", [card(3, "Happy New Year", motif="sparks"),
              sheet(6, "Example Bank", "Never share your OTP or PIN", "Call 1800-XXX-XXX")]),
    ("bank, how to pay", [sheet(8, "Example Bank", "How to use UPI", "Step 1: open the app", "Step 2: enter the amount")]),
    ("payment", [sheet(8, "Paid Rs 4,500", "To Gupta General Stores", "UPI transaction XXXX1234", dark=True)]),
    ("faith", [card(8, "ॐ नमः शिवाय", motif="lamps")]),
    ("faith with a good morning", [card(8, "Jai Shri Krishna", "Good Morning")]),
    ("faith behind a good morning", [card(4, "Good Morning"), card(5, "Om Sai Ram", motif="lamps")]),
    ("faith in Hindi", [card(8, "जय माता दी", "सुप्रभात")]),
    ("verse on several cards", [card(3, "Hare Krishna", "Have a blessed day"), card(3, "राधे राधे"),
                                card(3, "Have a blessed day")]),
    ("Friday wish", [card(8, "Jumma Mubarak", motif="crescent")]),
    ("school title", [sheet(8, "Example High School", "Republic Day Celebration", "Class 5 B")]),
    ("school notice", [card(3, "Good Morning Parents"), sheet(6, "Example High School", "Report at 7:30 am in uniform")]),
    ("society notice", [card(3, "Good Morning Residents"), sheet(6, "Water supply off", "Monday 10 am to 2 pm", "Secretary")]),
    ("shop offer", [card(3, "Happy New Year", motif="sparks"), card(6, "Annapurna Sweets", "Kaju katli Rs 800 a kg", "Order now")]),
    ("price list", [sheet(8, "Fresh Sabzi Corner", "Tomato 40", "Onion 35", "Potato 30")]),
    ("condolence", [sheet(8, "In loving memory", "Shri R. Example", "Prayer meeting Sunday 4 pm", dark=True)]),
    ("exercise lesson", [sheet(4, "Yoga for the back", "Day 3"), land(4), sheet(3, "Hold for 20 seconds")]),
    ("recipe", [sheet(4, "Masala chai", "2 cups water, 1 cup milk"), sheet(4, "Boil for 5 minutes")]),
    ("lesson with a good morning", [card(3, "Good Morning Students"), sheet(6, "Chapter 4", "3x + 5 = 20", "x = 5")]),
    ("a drawn film without words", [land(9, "hills")]),
    ("a drawn film with a good morning", [card(3, "Good Morning"), land(7, "sea")]),
    ("an empty film", [blank(8)]),
    ("a phone number at the end", [card(6, "Good Morning"), sheet(4, "Call Ramesh", "98XXX XXX10")]),
]

GREETINGS = [
    ("morning", [card(8, "Good Morning")]),
    ("morning with a wish", [card(8, "Good Morning", "Have a nice day")]),
    ("morning, line after line", [card(2, "Good Morning"), card(6, "Good Morning", "Have a nice day")]),
    ("morning from black", [blank(1), card(8, "Good Morning")]),
    ("morning on two cards", [card(4, "Good Morning"), card(4, "Have a nice day", motif="cup")]),
    ("morning in Hindi", [card(8, "सुप्रभात")]),
    ("morning in Hindi, two lines", [card(8, "शुभ प्रभात", "आपका दिन शुभ हो")]),
    ("morning in Marathi", [card(8, "शुभ सकाळ")]),
    ("morning in Latin letters", [card(8, "Shubh Prabhat")]),
    ("night", [card(8, "Good Night", "Sweet Dreams", motif="moon")]),
    ("night in Hindi", [card(8, "शुभ रात्रि", motif="moon")]),
    ("evening", [card(8, "Good Evening")]),
    ("Sunday", [card(8, "Happy Sunday", motif="cup")]),
    ("birthday", [card(8, "Happy Birthday", motif="balloons")]),
    ("birthday, twice", [card(4, "Happy Birthday", motif="cake"), card(4, "Happy Birthday to you", motif="balloons")]),
    ("birthday in Hindi", [card(8, "जन्मदिन की शुभकामनाएं", motif="cake")]),
    ("new year", [card(8, "Happy New Year 2027", motif="sparks")]),
    ("new year in Hindi", [card(8, "नव वर्ष की शुभकामनाएं", motif="sparks")]),
]


# --- Drawing ------------------------------------------------------------------

def load_art():
    sys.path[:0] = [str(ROOT / "testdata"), str(ROOT / "testdata/cards")]
    import art
    import draw_cards
    return art, draw_cards


def fetch_photos():
    """By kind, in the order of testdata/people_photos.csv."""
    from PIL import Image

    rows = [line.split(",") for line in (ROOT / "testdata/people_photos.csv").read_text().split()[1:]]
    wanted = {detail["which"] for _, scenes in TRAPS for _, _, detail in scenes if "which" in detail}

    def download(which):
        number = [number for number, kind in rows if kind == which[0]][which[1]]
        for wait in (2, 10, 30, None):
            try:
                with urllib.request.urlopen(SOURCE.format(number), timeout=60) as answer:
                    return which, Image.open(io.BytesIO(answer.read())).convert("RGB")
            except OSError:
                if wait is None:
                    raise
                time.sleep(wait)

    with ThreadPoolExecutor(8) as pool:
        return dict(pool.map(download, sorted(wanted)))


class Painter:
    """Paints the pictures of one scene, which moves a little all the time."""

    def __init__(self, rng, photos):
        self.art, self.cards = load_art()
        self.rng, self.photos = rng, photos

    def words(self, img, lines, box, ink, largest=70, **paint):
        parts = [(line, 1.0 if at == 0 else 0.6) for at, line in enumerate(lines)]
        layer = self.cards.text_layer(parts, "noto", box[2] - box[0], box[3] - box[1], largest, ink, self.rng, **paint)
        return self.cards.place(img, layer, box)

    def pictures(self, seconds, kind, detail):
        from PIL import Image, ImageDraw, ImageOps

        w, h = SIZE
        lines = detail.get("lines", ())
        moving = False
        if kind in ("card", "framed"):
            # In strong colours, as such cards are. The rules hold a pale one for a page, and
            # then a trap would prove nothing.
            top, foot, ink = self.rng.choice((
                ((255, 170, 40), (255, 215, 90), (110, 10, 40)), ((190, 20, 80), (90, 10, 70), (255, 240, 180)),
                ((30, 110, 200), (20, 40, 120), (255, 245, 200)), ((20, 130, 90), (10, 70, 70), (255, 250, 210)),
                ((255, 150, 170), (255, 200, 120), (90, 10, 60))))
            img = self.art.gradient(SIZE, top, foot)
            self.art.decorate(img, self.rng, detail.get("motif", "flowers"), (190, 40, 70))
            img = self.words(img, lines, (30, 230, w - 30, 430) if kind == "framed" else (30, 250, w - 30, 600), ink)
            if kind == "framed":
                side = int(w * detail["share"])
                face = ImageOps.fit(self.photos[detail["which"]], (side, side))
                round_mask = Image.new("L", (side, side), 0)
                ImageDraw.Draw(round_mask).ellipse((0, 0, side - 1, side - 1), fill=255)
                img.paste(face, ((w - side) // 2, 450), round_mask)
            moving = True
        elif kind == "sheet":
            back, ink = ((22, 28, 40), (240, 240, 235)) if detail["dark"] else ((250, 210, 120), (30, 40, 70))
            img = self.words(Image.new("RGB", SIZE, back), lines, (30, 180, w - 30, 660), ink, 54)
        elif kind == "news":
            img = self.art.gradient(SIZE, (30, 60, 130), (12, 20, 50))
            d = ImageDraw.Draw(img)
            d.rectangle((0, 560, w, 680), fill=(200, 20, 30))
            d.rectangle((0, 680, w, 760), fill=(250, 250, 250))
            img = self.words(img, lines[:1], (10, 565, w - 10, 675), (255, 255, 255), 44)
            img = self.words(img, lines[1:], (10, 685, w - 10, 755), (20, 20, 20), 30)
        elif kind == "land":
            img = self.art.scene(self.rng, SIZE, detail["name"])
        elif kind == "blank":
            img = Image.new("RGB", SIZE, detail["colour"])
        else:
            # Slowly nearer, as the makers of such videos do.
            whole = ImageOps.fit(self.photos[detail["which"]], (int(w * 1.1), int(h * 1.1)))
            count = max(1, round(seconds * RATE))
            for at in range(count):
                cut = 0.1 * at / count / 2
                box = (whole.width * cut, whole.height * cut, whole.width * (1 - cut), whole.height * (1 - cut))
                now = whole.resize(SIZE, box=box)
                yield self.words(now, lines, (20, 640, w - 20, 800), (255, 255, 255), 60, outline=(0, 0, 0)) if lines else now
            return
        petals = [(self.rng.random(), self.rng.random(), self.rng.uniform(4, 9)) for _ in range(14)]
        for at in range(max(1, round(seconds * RATE))):
            now = img.copy()
            if moving:
                d = ImageDraw.Draw(now)
                for x, y, r in petals:
                    px = w * x + 12 * math.sin(at / 3 + x * 9)
                    py = h * ((y + at * 0.02) % 1)
                    d.ellipse((px - r, py - r * 0.6, px + r, py + r * 0.6), fill=(240, 120, 150))
            yield now


def ffmpeg():
    if found := shutil.which("ffmpeg"):
        return found
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def film(job):
    path, scenes, seed, photos = job
    painter = Painter(random.Random(seed), photos)
    # As small as WhatsApp makes them, so that the grain of a photo suffers as it does there.
    run = subprocess.Popen(
        [ffmpeg(), "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "{}x{}".format(*SIZE),
         "-r", str(RATE), "-i", "-", "-r", "24", "-c:v", "libx264", "-profile:v", "main", "-pix_fmt", "yuv420p",
         "-b:v", "700k", "-maxrate", "900k", "-bufsize", "1800k", "-movflags", "+faststart", str(path)],
        stdin=subprocess.PIPE)
    for scene in scenes:
        for picture in painter.pictures(*scene):
            run.stdin.write(picture.convert("RGB").tobytes())
    run.stdin.close()
    if run.wait():
        raise RuntimeError(f"ffmpeg failed for {path.name}")


def make(folder, which="all"):
    target = pathlib.Path(folder, CHAT)
    target.mkdir(parents=True, exist_ok=True)
    notes, jobs = {}, []
    everything = [("trap", *t) for t in TRAPS] + [("greeting", *g) for g in GREETINGS]
    photos = fetch_photos() if which != "drawn" else {}
    for number, (kind, what, scenes) in enumerate(everything):
        with_photo = any("which" in detail for _, _, detail in scenes)
        if which != "all" and with_photo != (which == "photos"):
            continue
        name = f"VID-20261230-WA{number:04}.mp4"
        notes[name] = {"kind": kind, "what": what}
        jobs.append((target / name, scenes, number, photos))
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(film, jobs))
    pathlib.Path(folder, f"notes-{which}.json").write_text(json.dumps(notes, ensure_ascii=False, indent=1))
    print(f"{len(notes)} videos, {sum(n['kind'] == 'trap' for n in notes.values())} of them traps")


# --- Judging ------------------------------------------------------------------

def score(folder, said):
    notes = {}
    for file in pathlib.Path(folder).glob("notes-*.json"):
        notes.update(json.loads(file.read_text(encoding="utf-8")))
    text = pathlib.Path(said).read_text(encoding="utf-8")
    rows = {row["name"]: row for row in map(json.loads, re.findall(r"^\{.*\}$", text, re.M))}
    missing = notes.keys() - rows.keys()
    if missing or not notes:
        sys.exit(f"::error::The app said nothing about {len(missing)} videos, such as {min(missing, default='any')}.")
    wrong, found, greetings = [], 0, 0
    for name, note in sorted(notes.items()):
        row = rows[name]
        print(f"{note['kind']:9} {row['greeting'] or '-':13} {note['what']}")
        if row["ticked"]:
            wrong.append(f"{note['what']} is ticked")
        if note["kind"] == "greeting":
            greetings += 1
            found += row["greeting"] is not None
        elif row["greeting"]:
            wrong.append(f"{note['what']} stands among the greetings")
    print(f"{len(notes) - greetings} traps, {len(wrong)} wrong. {found} of {greetings} greetings found.")
    if wrong:
        sys.exit(f"::error::{'; '.join(wrong)}")
    # Otherwise no trap would prove anything. The wishes for a new year count only around it.
    if found < greetings * 0.6:
        sys.exit("::error::Too few greetings are found.")


if __name__ == "__main__":
    {"make": make, "score": score}[sys.argv[1]](*sys.argv[2:])
