#!/usr/bin/env python3
"""Draws what arrives on a phone in the fourteen days that days_on_emulator.py lives through.

Every day has its folder, with the images as the chat apps and the camera would have saved
them: greetings, birthdays and quotes, on a festival its cards too, some images that came
before, and a few photos of one's own. `before` holds photos from the same weeks of earlier
years, for "You kept this one". The words are those of the test gallery, and nothing is
real. Needs Pillow, like testdata/make_gallery.py.
Usage: days_gallery.py <new folder>
"""
import os
import pathlib
import random
import shutil
import sys
from datetime import datetime, timedelta
from multiprocessing import Pool

ROOT = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "testdata"))
import art  # noqa: E402
import make_gallery as gallery  # noqa: E402
import words  # noqa: E402

CHAT = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
CAMERA = "DCIM/Camera"

# day: (forwards, how many of them for each festival, photos of one's own)
DAYS = {
    "2027-01-09": (14, {}, 2),
    "2027-01-10": (22, {}, 3),
    "2027-01-11": (18, {}, 1),
    "2027-01-12": (12, {}, 2),
    "2027-01-13": (16, {"lohri": 4}, 1),
    "2027-01-14": (40, {"lohri": 16, "makar-sankranti": 6, "pongal": 4}, 3),
    "2027-01-15": (40, {"makar-sankranti": 14, "pongal": 12}, 2),
    "2027-01-16": (20, {"pongal": 4}, 2),
    "2027-01-17": (24, {"pongal": 2}, 3),
    "2027-01-18": (15, {}, 1),
    "2027-01-19": (12, {}, 1),
    "2027-01-20": (13, {}, 2),
    "2027-01-21": (10, {}, 1),
    "2027-01-25": (18, {"republic-day": 4}, 2),
    "2027-01-26": (40, {"republic-day": 26}, 3),
    "2027-01-27": (15, {}, 1),
    "2027-02-06": (20, {}, 2),
    "2027-02-09": (12, {}, 1),
}
# One in so many has been on the phone before.
AGAIN = 8


def morning(rng):
    turn = rng.random()
    if turn < 0.12:
        _, head, line = rng.choice(words.GOOD_NIGHT)
        return [(head, 1.0), (line, 0.55)], rng.choice(("moon", "crescent"))
    head, line = rng.choice(
        words.GOOD_MORNING_EN + words.GOOD_MORNING_HI + words.GOOD_MORNING_LATN
    )
    return [(head, 1.0), (line, 0.55)], rng.choice(("sun", "flowers", "cup", "leaves", "petals"))


def everyday(rng):
    turn = rng.random()
    if turn < 0.62:
        return morning(rng)
    if turn < 0.82:
        return [(rng.choice(words.QUOTES)[1], 0.75)], rng.choice(("marks", "leaves", "flowers"))
    if turn < 0.92:
        _, head, line = rng.choice(words.BIRTHDAYS)
        return [(head, 1.0), (line, 0.5)], rng.choice(("balloons", "cake", "hearts"))
    _, _, head, line = rng.choice(words.DEVOTIONAL)
    return [(head, 1.0), (line, 0.55)], rng.choice(("lamps", "petals", "flowers"))


def festival(rng, slug):
    _, _, motif, en, en2, hi, latn = next(
        f for f in words.FESTIVALS if f[0].rsplit("-", 1)[0] == slug
    )
    parts = rng.choice(([(en, 1.0)], [(en, 1.0), (en2, 0.5)], [(hi, 1.0)], [(latn, 1.0)]))
    return parts, motif


def plan():
    """(day's folder, path, time, what to draw)"""
    jobs = []
    for day, (count, festivals, photos) in DAYS.items():
        date = datetime.fromisoformat(day).replace(tzinfo=gallery.INDIA)
        rng = random.Random(f"days:{day}")
        kinds = [slug for slug, n in festivals.items() for _ in range(n)]
        kinds += [None] * (count - len(kinds))
        rng.shuffle(kinds)
        for i, slug in enumerate(kinds):
            # All before the person looks at the phone in the evening.
            time = date + timedelta(hours=5, seconds=i * 41000 // count + rng.randint(0, 600))
            name = f"{CHAT}/IMG-{date:%Y%m%d}-WA{i:04}.jpg"
            parts, motif = festival(rng, slug) if slug else everyday(rng)
            jobs.append((day, name, time, ("card", parts, motif)))
        for i in range(photos):
            time = date + timedelta(hours=9 + 3 * i, minutes=rng.randint(0, 59), seconds=7)
            scene = rng.choice(art.SCENES[:-1])
            jobs.append((day, f"{CAMERA}/IMG_{time:%Y%m%d_%H%M%S}.jpg", time, ("photo", scene)))
    # The same week in other years.
    date = datetime(2027, 1, 6, 17, 10, 12, tzinfo=gallery.INDIA)
    for i in range(18):
        time = (date + timedelta(days=2 * i)).replace(year=(2026, 2024, 2022)[i % 3])
        scene = art.SCENES[i % (len(art.SCENES) - 1)]
        jobs.append(("before", f"{CAMERA}/IMG_{time:%Y%m%d_%H%M%S}.jpg", time, ("photo", scene)))
    return jobs


def draw(job):
    out, day, path, time, what = job
    item = {
        "name": f"days:{day}:{path}",
        "path": path,
        "source": "camera" if path.startswith(CAMERA) else "whatsapp",
        "date": time,
        "draw": what,
    }
    file = pathlib.Path(out) / day / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_bytes(gallery.encode(item, gallery.render(item)))
    touch(file, time)


def touch(file, time):
    os.utime(file, (time.timestamp(), time.timestamp()))


def main():
    out = pathlib.Path(sys.argv[1])
    shutil.rmtree(out, ignore_errors=True)
    jobs = plan()
    with Pool() as pool:
        pool.map(draw, [(str(out), *job) for job in jobs], chunksize=4)
    # Some come once more, days later: the same file with a new name.
    rng = random.Random("days:again")
    earlier = []
    for day, path, time, what in jobs:
        if what[0] != "card":
            continue
        file = out / day / path
        old = [f for f, d in earlier if d < day]
        if old and rng.random() < 1 / AGAIN:
            file.write_bytes(rng.choice(old).read_bytes())
            touch(file, time)
        else:
            earlier.append((file, day))
    print(len(jobs), "images in", out)


if __name__ == "__main__":
    main()
