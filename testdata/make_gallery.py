#!/usr/bin/env python3
"""Draws the test gallery and writes labels.csv. See README.md.

    python3 testdata/make_gallery.py            draw it into testdata/gallery
    python3 testdata/make_gallery.py --check    draw it again somewhere else and
                                                compare it with labels.csv
"""

import argparse
import csv
import hashlib
import io
import os
import random
import shutil
import sys
import tempfile
from collections import Counter, defaultdict
from datetime import datetime, timedelta, timezone
from multiprocessing import Pool
from pathlib import Path

HERE = Path(__file__).resolve().parent
PILLOW = (HERE / "requirements.txt").read_text().strip().split("==")[1]

try:
    import PIL
    from PIL import Image, ImageDraw, ImageEnhance, features
except ImportError:
    sys.exit(f"Pillow is missing. Run: pip install -r {HERE / 'requirements.txt'}")
if PIL.__version__ != PILLOW:
    # Another version draws and compresses a little differently.
    sys.exit(f"Pillow {PILLOW} is needed, this is {PIL.__version__}. Run: pip install -r {HERE / 'requirements.txt'}")
if not features.check("raqm") or not features.check("fribidi"):
    sys.exit("Hindi cannot be drawn correctly here. Install the system library FriBiDi (Ubuntu: libfribidi0).")

import art  # noqa: E402
import words  # noqa: E402

INDIA = timezone(timedelta(hours=5, minutes=30))
MEDIA = "Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images"
FOLDERS = {  # name -> (MediaSource in the contract, folder on the phone)
    "whatsapp": ("whatsapp", MEDIA),
    "whatsapp_sent": ("whatsapp", f"{MEDIA}/Sent"),
    "whatsapp_old": ("whatsapp", "WhatsApp/Media/WhatsApp Images"),
    "business": ("whatsappBusiness", "Android/media/com.whatsapp.w4b/WhatsApp Business/Media/WhatsApp Business Images"),
    "telegram": ("telegram", "Pictures/Telegram"),
    "instagram": ("instagram", "Pictures/Instagram"),
    "download": ("download", "Download"),
    "screenshot": ("screenshot", "Pictures/Screenshots"),
    "camera": ("camera", "DCIM/Camera"),
}
TICKABLE = {"goodMorning", "festivals", "birthdays", "quotes"}
COLUMNS = ["path", "kind", "shelf", "festival_key", "guards", "may_tick", "language", "text", "trap", "source",
           "date", "width", "height", "bytes", "copy_group", "copy_kind", "best_copy", "sha256"]


def rng_for(name):
    return random.Random(f"test-gallery-1:{name}")


# --- Planning: what will be drawn, before anything is drawn -------------------

def plan():
    items = []

    def add(kind, shelf, draw, *, language="", text=(), place=None, date=None, guards="", festival="", trap=""):
        number = sum(1 for i in items if i["kind"] == kind)
        name = f"{kind}-{number:03}"
        rng = rng_for("plan:" + name)
        place = place or rng.choices(("whatsapp", "whatsapp_old", "whatsapp_sent", "business", "telegram", "instagram", "download"),
                                     (70, 9, 4, 6, 6, 2, 3))[0]
        if date is None:
            date = datetime(2026, 12, 23, tzinfo=INDIA) - timedelta(days=int(rng.random() ** 1.6 * 540))
        date = date.replace(hour=rng.randint(6, 22), minute=rng.randint(0, 59), second=rng.randint(0, 59))
        if place == "camera":
            guards = " ".join(filter(None, ("takenWithCamera", guards)))
        items.append(dict(name=name, kind=kind, shelf=shelf, draw=draw, language=language, text=list(text), place=place,
                          date=date, guards=guards, festival=festival, trap=trap, group="", copy_kind="", source_name=None))

    def card(kind, shelf, language, parts, motifs, **more):
        n = sum(1 for i in items if i["kind"] == kind)
        motif = motifs[n % len(motifs)]
        add(kind, shelf, ("card", parts, motif), language=language, text=[p[0] for p in parts], **more)

    morning = ("sun", "flowers", "cup", "leaves", "petals", "flowers", "sun")
    for turn in range(3):
        for language, pairs in (("en", words.GOOD_MORNING_EN), ("hi", words.GOOD_MORNING_HI), ("hi-Latn", words.GOOD_MORNING_LATN)):
            for head, line in pairs:
                card("good_morning", "goodMorning", language, [(head, 1.0), (line, 0.55)], morning)
    for turn in range(2):
        for language, head, line in words.GOOD_NIGHT:
            card("good_night", "goodMorning", language, [(head, 1.0), (line, 0.55)], ("moon", "crescent"))

    for key, day, motif, en, en2, hi, latn in words.FESTIVALS:
        when = datetime.fromisoformat(day).replace(tzinfo=INDIA)
        for i, (language, parts) in enumerate((("en", [(en, 1.0)]), ("en", [(en, 1.0), (en2, 0.5)]), ("hi", [(hi, 1.0)]), ("hi-Latn", [(latn, 1.0)]))):
            card("festival", "festivals", language, parts, (motif,), festival=key, date=when + timedelta(days=(0, -1, 0, 1)[i]))

    for turn in range(2):
        for language, head, line in words.BIRTHDAYS:
            card("birthday", "birthdays", language, [(head, 1.0), (line, 0.5)], ("balloons", "cake", "hearts", "sparks", "flowers"))
        for language, line in words.QUOTES:
            card("quote", "quotes", language, [(line, 0.75)], ("marks", "leaves", "marks", "flowers", "moon"))
    for language, _, head, line in words.DEVOTIONAL:
        card("devotional", "devotional", language, [(head, 1.0), (line, 0.55)], ("lamps", "petals", "flowers", "sun"))

    def filled(rng, title, rows, day):
        values = dict(n=rng.choice(words.NAMES), h=rng.choice(words.NAMES_HI), c=rng.choice(words.CITIES), d=day.strftime("%d/%m/%Y"),
                      a=f"{rng.randint(1, 9)},{rng.randint(100, 999)}.00", r=f"000{rng.randint(10000, 99999)}", s=f"{rng.randint(100000, 999999)}")
        return title, [r.format(**values) for r in rows]

    def documents(kind, table, turns, guard):
        for turn in range(turns):
            for i, (language, title, rows) in enumerate(table):
                rng = rng_for(f"{kind}:{turn}:{i}")
                day = datetime(2026, 12, 20, tzinfo=INDIA) - timedelta(days=rng.randint(0, 500))
                title, rows = filled(rng, title, rows, day)
                photographed = turn == turns - 1  # one round is photographed with the phone itself
                add(kind, "protected", ("paper", title, rows, "ticket" if kind == "ticket" else "paper", photographed), language=language,
                    text=[title, *rows], guards=guard, date=day, place="camera" if photographed else rng.choice(("whatsapp", "whatsapp", "whatsapp", "download", "business")))

    documents("bill", words.BILLS, 4, "bill")
    documents("ticket", words.TICKETS, 4, "ticket")
    documents("medical", words.MEDICAL, 4, "medical")
    documents("document", [(l, t, r) for l, look, t, r in words.DOCUMENTS if look == "paper"], 3, "document")
    for turn in range(3):
        for i, (language, look, title, rows) in enumerate(words.DOCUMENTS):
            if look == "id":
                title, rows = filled(rng_for(f"id:{turn}:{i}"), title, rows, datetime(2026, 1, 1))
                add("id_card", "protected", ("id_card", title, rows), language=language, text=[title, *rows, "SPECIMEN"], guards="document",
                    place=("whatsapp", "download", "whatsapp")[turn])

    for turn in range(4):
        for i, (language, kind, shelf, guards, title, rows) in enumerate(words.SCREENS):
            rng = rng_for(f"screen:{turn}:{i}")
            day = datetime(2026, 12, 22, tzinfo=INDIA) - timedelta(days=rng.randint(0, 300))
            title, rows = filled(rng, title, rows, day)
            add("screenshot", shelf or "notSure", ("screen", kind, title, rows), language=language, text=[title, *rows], guards=guards, date=day, place="screenshot")

    for i in range(44):
        add("photo", "protected", ("photo", art.SCENES[i % len(art.SCENES)]), place="camera", trap="temple_from_camera" if art.SCENES[i % len(art.SCENES)] == "temple" else "")
    for i in range(24):
        name = art.SCENES[i % (len(art.SCENES) - 1)]
        add("received_photo", "notSure", ("received", name), place=("whatsapp", "whatsapp", "telegram", "whatsapp_old")[i % 4])

    for name, language, shelf, guards, look, title, rows in words.TRAPS:
        draw = ("screen", "chat", title, rows) if look == "screen" else ("paper", title, rows, look, False)
        add("trap", shelf, draw, language=language, text=[title, *rows], guards=guards, trap=name, place="screenshot" if look == "screen" else "whatsapp")
    # A greeting on a board, photographed by the person. It is their photo.
    for head in ("Good Morning", "Happy Diwali", "सुप्रभात"):
        add("trap", "protected", ("board", head), language="hi" if head == "सुप्रभात" else "en", text=[head], trap="greeting_in_own_photo", place="camera")
    # Two shots of the same view, seconds apart. Camera photos are never grouped.
    for i in range(4):
        base = items[[x["kind"] for x in items].index("photo") + i * 3]
        add("trap", "protected", ("burst", base["name"], base["draw"][1]), trap="camera_burst", place="camera")
        items[-1]["date"] = base["date"] + timedelta(seconds=2)

    return items + copies(items)


def copies(items):
    """Repeats of images that arrived on chat: the same file, a smaller one, or a re-compressed one."""
    rng = rng_for("copies")
    made = []
    for kind, count in (("good_morning", 28), ("good_night", 5), ("festival", 24), ("birthday", 6), ("quote", 12), ("devotional", 6),
                        ("bill", 4), ("id_card", 2), ("received_photo", 6)):
        pool = [i for i in items if i["kind"] == kind and i["place"] != "camera"]
        for n, item in enumerate(rng.sample(pool, count)):
            item["group"], item["copy_kind"] = f"copy-{item['name']}", "original"
            ways = [("exact",), ("resized",), ("recompressed",), ("exact", "resized"), ("exact", "exact", "recompressed")][n % 5]
            for m, way in enumerate(ways):
                # A festival copy stays near its festival.
                later = timedelta(hours=rng.randint(1, 20)) if kind == "festival" else timedelta(days=rng.randint(1, 60), minutes=rng.randint(0, 200))
                date = min(item["date"] + later, datetime(2026, 12, 24, 9, m, tzinfo=INDIA))
                made.append({**item, "name": f"{item['name']}-{way}-{m}", "copy_kind": way, "source_name": item["name"], "date": date,
                             "place": rng.choice(("whatsapp", "whatsapp", "whatsapp", "whatsapp_old", "telegram"))})
    return made


def name_files(items):
    """Give every image the name its app would have given it."""
    counters = {}
    for item in sorted(items, key=lambda i: (i["date"], i["name"])):
        source, folder = FOLDERS[item["place"]]
        stamp, rng = item["date"], rng_for("file:" + item["name"])
        day = f"{stamp:%Y%m%d}"
        if source in ("whatsapp", "whatsappBusiness"):
            number = counters[day] = counters.get(day, rng.randint(0, 30)) + 1
            file = f"IMG-{day}-WA{number:04}.jpg"
        else:
            file = {
                "camera": f"IMG_{day}_{stamp:%H%M%S}.jpg",
                "screenshot": f"Screenshot_{day}-{stamp:%H%M%S}.png",
                "telegram": f"IMG_{day}_{stamp:%H%M%S}_{rng.randint(100, 999)}.jpg",
                "instagram": f"IMG_{day}_{stamp:%H%M%S}_{rng.randint(100, 999)}.jpg",
                "download": f"image-{rng.randint(100000, 999999)}.jpg",
            }[source]
        item["source"], item["path"] = source, f"{folder}/{file}"
    repeated = [p for p, n in Counter(i["path"] for i in items).items() if n > 1]
    if repeated:
        raise SystemExit(f"Two images share a name: {repeated}")


# --- Drawing ------------------------------------------------------------------

def render(item):
    rng = rng_for("draw:" + item["name"])
    what, *args = item["draw"]
    if what == "card":
        return art.card(rng, *args)
    if what == "paper":
        return art.paper(rng, *args)
    if what == "id_card":
        return art.id_card(rng, *args)
    if what == "screen":
        return art.screen(rng, *args)
    if what == "photo":
        return art.scene(rng, (2592, 1944), args[0])
    if what == "received":
        return art.scene(rng, (1600, 1200), args[0])
    if what == "board":
        img = art.scene(rng, (2592, 1944), "city")
        ImageDraw.Draw(img).rectangle((620, 520, 1970, 1420), fill=(34, 60, 48), outline=(140, 96, 60), width=36)
        art.text_block(img, (720, 600, 1870, 1340), [(args[0], 1.0)], "fancy", (240, 240, 230), 260)
        return img
    if what == "burst":  # the other shot again, from a slightly different place
        img = art.scene(rng_for("draw:" + args[0]), (2592, 1944), args[1])
        return ImageEnhance.Brightness(img.crop((40, 30, 2592, 1944)).resize((2592, 1944))).enhance(1.04)
    raise ValueError(what)


def encode(item, img):
    rng = rng_for("encode:" + item["name"])
    out = io.BytesIO()
    if item["path"].endswith(".png"):
        img.save(out, "PNG")
        return out.getvalue()
    exif = Image.Exif()
    if item["source"] == "camera":  # chat apps strip these details, cameras write them
        taken = f"{item['date']:%Y:%m:%d %H:%M:%S}"
        exif[0x010F], exif[0x0110], exif[0x0132] = "Testphone", "Testphone One", taken
        exif.get_ifd(0x8769).update({0x9003: taken, 0x829A: 1 / 120, 0x8827: 100})
    img.save(out, "JPEG", quality=rng.randint(86, 93), exif=exif)
    return out.getvalue()


def make_family(job):
    """Draw one image and its copies. Returns what labels.csv needs to know."""
    out, item, family = job
    data = encode(item, render(item))
    done = []
    for member in [item, *family]:
        way, bytes_ = member["copy_kind"], data
        if way in ("resized", "recompressed"):
            rng, img = rng_for("copy:" + member["name"]), Image.open(io.BytesIO(data))
            if way == "resized":
                k = rng.uniform(0.45, 0.8)
                img = img.resize((round(img.width * k), round(img.height * k)), Image.Resampling.LANCZOS)
            buffer = io.BytesIO()
            img.save(buffer, "JPEG", quality=rng.randint(80, 86) if way == "resized" else rng.randint(35, 60))
            bytes_ = buffer.getvalue()
        path = Path(out) / member["path"]
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(bytes_)
        os.utime(path, (member["date"].timestamp(),) * 2)
        with Image.open(io.BytesIO(bytes_)) as img:
            done.append((member["name"], *img.size, len(bytes_), hashlib.sha256(bytes_).hexdigest()))
    return done


def label(items, facts):
    groups = defaultdict(list)
    for item in items:
        item["width"], item["height"], item["bytes"], item["sha256"] = facts[item["name"]]
        if item["group"]:
            groups[item["group"]].append(item)
    best = {min(g, key=lambda i: (-i["width"] * i["height"], -i["bytes"], i["date"], i["path"]))["name"] for g in groups.values()}
    rows = []
    for i in sorted(items, key=lambda i: i["path"]):
        is_best = i["name"] in best
        # An exact copy of an ordinary picture may be ticked too: another one stays.
        may = not i["guards"] and not is_best and (i["shelf"] in TICKABLE or (i["shelf"] == "notSure" and i["copy_kind"] == "exact"))
        rows.append(dict(path=i["path"], kind=i["kind"], shelf=i["shelf"], festival_key=i["festival"], guards=i["guards"], may_tick="yes" if may else "no",
                         language=i["language"], text=" | ".join(i["text"]), trap=i["trap"], source=i["source"], date=i["date"].isoformat(),
                         width=i["width"], height=i["height"], bytes=i["bytes"], copy_group=i["group"], copy_kind=i["copy_kind"],
                         best_copy="yes" if is_best else "", sha256=i["sha256"]))
    return rows


def build(out):
    items = plan()
    name_files(items)
    families = defaultdict(list)
    for item in items:
        if item["source_name"]:
            families[item["source_name"]].append(item)
    jobs = [(str(out), i, families[i["name"]]) for i in items if not i["source_name"]]
    facts = {}
    with Pool() as pool:
        for n, done in enumerate(pool.imap_unordered(make_family, jobs, chunksize=4), 1):
            facts.update({name: rest for name, *rest in done})
            if n % 100 == 0:
                print(f"{n} of {len(jobs)} drawn", flush=True)
    text = io.StringIO()
    writer = csv.DictWriter(text, COLUMNS, lineterminator="\n")
    writer.writeheader()
    rows = label(items, facts)
    writer.writerows(rows)
    return rows, text.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="change nothing, only compare")
    args = parser.parse_args()
    labels = HERE / "labels.csv"
    if args.check:
        with tempfile.TemporaryDirectory() as folder:
            _, text = build(Path(folder))
        if text != labels.read_text(encoding="utf-8"):
            sys.exit("Different: this gallery is not the one described in labels.csv.")
        print("Same gallery, to the last byte.")
        return
    out = HERE / "gallery"
    shutil.rmtree(out, ignore_errors=True)
    rows, text = build(out)
    labels.write_text(text, encoding="utf-8")
    print(f"{len(rows)} images, {sum(r['bytes'] for r in rows) / 1e6:.0f} MB, in {out}")
    print("  ".join(f"{k}: {n}" for k, n in sorted(Counter(r["shelf"] for r in rows).items())))
    print(f"may be ticked: {sum(r['may_tick'] == 'yes' for r in rows)}")


if __name__ == "__main__":
    main()
