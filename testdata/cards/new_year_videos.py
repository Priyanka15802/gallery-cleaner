#!/usr/bin/env python3
"""C53: New Year videos and moving pictures, as they come on WhatsApp, and traps beside
them. Drawn with tool/video_greetings.py's painter, so the engine_lab's video run and
its score can judge them as they judge the greeting videos (greetings.yml).

    python testdata/cards/new_year_videos.py <folder>     needs Pillow, ffmpeg

Writes <folder>/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Video (upright
videos of 6 to 10 seconds) and .../WhatsApp Animated Gifs (moving pictures of 3
seconds, which WhatsApp keeps as short videos), and <folder>/notes-newyear.json.
Every word is written here; nothing is copied, no photo of anybody is used.
"""
import json
import os
import pathlib
import sys
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tool"))

import video_greetings as V  # noqa: E402
from video_greetings import blank, card, land, news, sheet  # noqa: E402

MEDIA = "Android/media/com.whatsapp/WhatsApp/Media"
VIDEO, MOVING = f"{MEDIA}/WhatsApp Video", f"{MEDIA}/WhatsApp Animated Gifs"

GREETINGS = [
    ("new year", VIDEO, [card(8, "Happy New Year 2027", motif="sparks")]),
    ("new year with a wish", VIDEO, [card(8, "Happy New Year 2027", "May this year bring you joy", motif="sparks")]),
    ("welcome the year", VIDEO, [card(8, "Welcome 2027", "Happy New Year", motif="sparks")]),
    ("goodbye and welcome", VIDEO, [card(4, "Goodbye 2026", motif="sparks"), card(5, "Welcome 2027", motif="sparks")]),
    ("countdown", VIDEO, [sheet(1, "3", dark=True), sheet(1, "2", dark=True), sheet(1, "1", dark=True),
                          card(6, "Happy New Year 2027", motif="sparks")]),
    ("from black", VIDEO, [blank(1), card(8, "Happy New Year", motif="sparks")]),
    ("sunrise, then the wish", VIDEO, [land(3, "sea"), card(6, "Happy New Year 2027", "Have a bright year ahead")]),
    ("cheers", VIDEO, [card(8, "Cheers to 2027", motif="balloons")]),
    ("good morning on the first", VIDEO, [card(8, "Good Morning", "Happy New Year 2027", motif="sun")]),
    ("an earlier year's number", VIDEO, [card(8, "Happy New Year 2026", motif="sparks")]),
    ("new year in Hindi", VIDEO, [card(8, "नव वर्ष 2027 की हार्दिक शुभकामनाएं", motif="sparks")]),
    ("new year in Hindi, mubarak", VIDEO, [card(8, "नया साल मुबारक हो", motif="balloons")]),
    ("goodbye and welcome in Hindi", VIDEO, [card(4, "अलविदा 2026", motif="sparks"), card(5, "स्वागत 2027", motif="sparks")]),
    ("good morning in Hindi on the first", VIDEO, [card(8, "सुप्रभात", "नए साल की शुभकामनाएं", motif="sun")]),
    ("new year in Latin letters", VIDEO, [card(8, "Naya saal mubarak ho", motif="sparks")]),
    ("new year in Latin letters, 2027", VIDEO, [card(8, "Naye saal ki shubhkamnayein 2027", motif="flowers")]),
    ("new year in Marathi", VIDEO, [card(8, "नवीन वर्षाच्या हार्दिक शुभेच्छा", motif="sparks")]),
    ("new year, two cards", VIDEO, [card(4, "Happy New Year", motif="sparks"), card(5, "Stay happy in 2027", motif="flowers")]),
    ("moving: new year", MOVING, [card(3, "Happy New Year 2027", motif="sparks")]),
    ("moving: new year, short", MOVING, [card(3, "Happy New Year", motif="balloons")]),
    ("moving: welcome", MOVING, [card(3, "Welcome 2027", motif="sparks")]),
    ("moving: Hindi", MOVING, [card(3, "नव वर्ष की शुभकामनाएं", motif="sparks")]),
    ("moving: Latin letters", MOVING, [card(3, "Happy New Year 2027 dosto", motif="sparks")]),
    ("moving: good morning on the first", MOVING, [card(3, "Good Morning", "Happy New Year", motif="sun")]),
]

TRAPS = [
    ("party for the night of 31 December", VIDEO, [card(3, "New Year's Eve Party", motif="sparks"),
                                                   sheet(6, "31 December, 9 pm onwards", "Gold Screen Lawns",
                                                         "Couple pass ₹1,XXX", "Call XXXXX XXX45")]),
    ("dinner invitation", VIDEO, [card(8, "You are invited", "New Year's Eve dinner at our home",
                                       "31 Dec, 8 pm, Flat 12", motif="flowers")]),
    ("a wish for one grandmother", VIDEO, [card(8, "Happy New Year 2027 to my Dadi", "from Riya", motif="balloons")]),
    ("message with the wish", VIDEO, [card(4, "Happy New Year Papa", motif="sparks"),
                                      sheet(5, "Please call when you land", "Train reaches at 6 am")]),
    ("school notice", VIDEO, [sheet(9, "Navyug English School", "School reopens on Monday 4 January 2027",
                                    "Report at 7:30 am in full uniform")]),
    ("sale until a date", VIDEO, [card(3, "New Year Sale", motif="sparks"),
                                  sheet(6, "Flat 20% off on all groceries", "Till 5 January 2027", "Call XXXXX XXX21")]),
    ("calendar of the year", VIDEO, [sheet(9, "Calendar 2027", "January February March", "Su Mo Tu We Th Fr Sa")]),
    ("news of the night", VIDEO, [card(3, "Happy New Year", motif="sparks"),
                                  news(6, "New Year crowds across the city", "Traffic advisory for 31 December")]),
]


def main():
    folder = pathlib.Path(sys.argv[1])
    notes, jobs = {}, []
    everything = [("trap", *t) for t in TRAPS] + [("greeting", *g) for g in GREETINGS]
    for number, (kind, what, where, scenes) in enumerate(everything):
        (folder / where).mkdir(parents=True, exist_ok=True)
        name = f"VID-20270101-WA{900 + number:04}.mp4"
        notes[name] = {"kind": kind, "what": what}
        jobs.append((folder / where / name, scenes, 5300 + number, {}))
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(V.film, jobs))
    (folder / "notes-newyear.json").write_text(json.dumps(notes, ensure_ascii=False, indent=1))
    print(f"{len(notes)} videos, {len(TRAPS)} of them traps")


if __name__ == "__main__":
    main()
