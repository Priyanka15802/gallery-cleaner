#!/usr/bin/env python3
"""Lets Android's monkey loose on the release build of the app, on a connected emulator with
a part of the drawn gallery: thousands of blind taps, and also drags, turning the phone, going
back, leaving the app and opening it again. It may answer the phone's own questions about
photos and the bin, but opens no other app.

After every thousand taps:
  - the app has not crashed, always responded, and Flutter reported no error;
  - every image is in the gallery, in the bin that the app knows of, or gone after the phone
    asked whether to delete it. No photo from the camera has moved, because the app has no way
    to tick one, and nothing that needs a tap of its own is ticked in advance;
  - the way back to the shelves is open.
At the end of each text size a walk by the buttons has to pass, with everything back out of
the bin, one image moved and deleted, and each image known to the app.

The same start number gives the same taps, but a phone is never exactly as fast twice.
Deletes images and the app's data, so it refuses to run on a real phone. Needs an emulator
image that allows root.
Usage: blind_taps_on_emulator.py <app.apk> <en | hi> <start number> [taps per text size]
"""
import collections
import json
import pathlib
import re
import shutil
import subprocess
import sys
import threading
import time
import xml.etree.ElementTree as ET

import tap_notes

ROOT = pathlib.Path(__file__).resolve().parent.parent
APP = json.loads((ROOT / "brand/brand.json").read_text("utf-8"))["appId"]
# As from the home screen. Without these words Android opens the app a second time, on top of
# a question that is still open.
START = f"-a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n {APP}/gallery.cleaner.app.MainActivity"
HOME = f"/data/user/0/{APP}"
DB = f"{HOME}/no_backup/scan.db"
SAME = f"{HOME}/before_the_taps"
OUT = ROOT / "out/taps"
LANGUAGES = {"en": "English", "hi": "हिन्दी", "mr": "मराठी"}
WORDS = {
    code: json.loads((ROOT / f"apps/app/lib/l10n/app_{code}.arb").read_text("utf-8"))
    for code in LANGUAGES
}
# Whose screens the monkey may open: the phone's questions about permissions, photos and the
# bin. The names differ between versions of Android, and those that are not there do nothing.
QUESTIONS = (
    "com.android.permissioncontroller",
    "com.google.android.permissioncontroller",
    "com.android.providers.media.module",
    "com.google.android.providers.media.module",
)
# About 1,000 taps. A tap is two events, and a drag is about ten.
EVENTS = 3400
MIX = {
    "touch": 68, "motion": 8, "pinchzoom": 1, "trackball": 0, "nav": 0, "majornav": 1,
    "syskeys": 8, "appswitch": 12, "flip": 0, "rotation": 2, "anyevent": 0,
}
PAUSE = 150  # milliseconds after each tap
# How many of the touches are taps, where the monkey does not say which.
TAPS = MIX["touch"] / (MIX["touch"] + MIX["motion"] + MIX["pinchzoom"])


class Wrong(Exception):
    pass


def adb(*args, binary=False, check=False):
    done = subprocess.run(["adb", *args], capture_output=True, timeout=300, check=check)
    return done.stdout if binary else done.stdout.decode("utf-8", "replace").replace("\r", "")


def sh(command, **options):
    return adb("shell", command, **options)


def db(question):
    """What the app has written down. Asks a copy, because sqlite3 as root must neither lock
    the app out nor write to its files, and says no to a file that is just being written."""
    copy = "/data/local/tmp/copy.db"
    command = (
        f"[ -s {DB} ] || exit 0; rm -f {copy}*; "
        f"for end in '' -wal -journal; do cp {DB}$end {copy}$end 2>/dev/null; done; "
        f"sqlite3 -separator '|' {copy}"
    )
    for _ in range(10):
        done = subprocess.run(
            ["adb", "shell", command], input=question.encode(), capture_output=True, timeout=60,
        )
        if done.returncode == 0 and not done.stderr:
            return done.stdout.decode("utf-8", "replace").replace("\r", "").splitlines()
        time.sleep(1)
    raise Wrong(f"The app's notes cannot be read: {done.stderr.decode('utf-8', 'replace')[:300]}")


def number(question):
    rows = db(question)
    return int(rows[0]) if rows and rows[0].isdigit() else 0


def wait_for(what, seconds, ready, pause=1):
    end = time.time() + seconds
    while True:
        if answer := ready():
            return answer
        if time.time() > end:
            raise Wrong(f"Waited in vain: {what}.")
        time.sleep(pause)


# --- The screen ---------------------------------------------------------------------------


class Screen:
    """What can be read on the phone right now."""

    def __init__(self):
        self.xml = ""
        # The dump ends with 0 also when it did not work.
        sh("rm -f /sdcard/screen.xml; uiautomator dump /sdcard/screen.xml")
        self.xml = sh("cat /sdcard/screen.xml 2>/dev/null")
        try:
            # Plain dictionaries, because an element without children counts as false.
            nodes = [n.attrib for n in ET.fromstring(self.xml[self.xml.index("<") :]).iter("node")]
        except (ValueError, ET.ParseError):
            nodes = []
        self.nodes = nodes
        self.is_app = any(node.get("package") == APP for node in nodes)

    @staticmethod
    def lines(node):
        return (node.get("content-desc") or node.get("text") or "").split("\n")

    @staticmethod
    def spot(node):
        left, top, right, bottom = map(int, re.findall(r"-?\d+", node.get("bounds")))
        return (left + right) // 2, (top + bottom) // 2

    def find(self, *keys):
        """The first of these texts of the app that is there, in any language."""
        for key in keys:
            wanted = {words[key] for words in WORDS.values()}
            there = [n for n in self.nodes if n.get("package") == APP and wanted & set(self.lines(n))]
            if there:
                # A heading can say the same as a button.
                return min(there, key=lambda n: n.get("clickable") != "true")
        return None

    def says(self, words):
        return next((n for n in self.nodes if words in self.lines(n)), None)

    def count(self, key):
        for node in self.nodes:
            for line in self.lines(node):
                for words in WORDS.values():
                    if (count := tap_notes.count_in(words[key], line)) is not None:
                        return count
        return None

    def tiles(self):
        return [n for n in self.nodes if n.get("package") == APP and n.get("checkable") == "true"]

    def answer(self, what):
        """Presses yes or no in a question of the phone, if one is open."""
        found = subprocess.run(
            [sys.executable, ROOT / "tool/find_button.py", what],
            input=self.xml, capture_output=True, text=True,
        ).stdout.split()
        if found:
            sh(f"input tap {found[0]} {found[1]}")
        return bool(found)

    def __str__(self):
        return "\n".join(
            f"   {n.get('package')} {' | '.join(self.lines(n))}" for n in self.nodes if any(self.lines(n))
        )


def tap(node):
    sh("input tap {} {}".format(*Screen.spot(node)))
    time.sleep(1)


def press(key, seconds=60):
    def there():
        if node := Screen().find(key):
            tap(node)
            return True
        return False

    wait_for(f'"{WORDS["en"][key]}" on the screen', seconds, there)


def picture(name):
    (OUT / f"{name}.png").write_bytes(adb("exec-out", "screencap -p", binary=True))


def in_front():
    return f"{APP}/" in "".join(
        line for line in sh("dumpsys window").splitlines() if "mCurrentFocus" in line
    )


def open_app():
    sh(f"am start -W {START}")


def first_screen():
    """Opens the app anew. A question of the phone stays open when the app is closed."""
    sh(f"am force-stop {APP}")
    open_app()

    def there():
        screen = Screen()
        if screen.find("welcomeButton"):
            return screen
        if screen.nodes and not screen.is_app and not screen.answer("no"):
            sh("input keyevent KEYCODE_BACK")
            time.sleep(1)
            open_app()
        return None

    return wait_for("the first screen", 90, there)


def allow():
    for name in ("READ_MEDIA_IMAGES", "READ_MEDIA_VIDEO", "READ_EXTERNAL_STORAGE"):
        sh(f"pm grant {APP} android.permission.{name} 2>/dev/null")


def to_the_shelves():
    """The way a person takes who no longer knows where they are."""
    sh("settings put system accelerometer_rotation 0; settings put system user_rotation 0")
    said_no = 0
    for step in range(40):
        screen = Screen()
        if screen.answer("no"):
            said_no += 1
        elif not screen.is_app:
            # Something without a No, such as the phone's sheet for sharing, or the home screen.
            if screen.nodes:
                sh("input keyevent KEYCODE_BACK")
            allow()
            open_app()
        elif screen.find("scanStopped", "scanFailed"):
            tap(screen.find("scanContinue", "tryAgain"))
        elif screen.find("shelvesTitle") and screen.find("binTitle"):
            return
        elif button := screen.find("welcomeButton"):
            tap(button)
        elif screen.find("permissionTitle", "permissionSelectedTitle"):
            # The person allows it in the phone's settings, and comes back.
            sh("input keyevent KEYCODE_HOME")
            allow()
            time.sleep(1)
            open_app()
            time.sleep(1)
            if button := Screen().find("permissionButton", "permissionAskAgain"):
                tap(button)
        elif step % 8 == 7:
            # A long page of large text can hide its button.
            sh("input swipe 360 1100 360 300 200")
        else:
            sh("input keyevent KEYCODE_BACK")
        time.sleep(1)
    raise Wrong("There is no way back to the shelves")


# --- The images ---------------------------------------------------------------------------


def look_at_images():
    paths = sh(
        "cd /data/media/0 && find . -type f "
        r"\( -name '*.jpg' -o -name '*.jpeg' -o -name '*.png' -o -name '*.webp' -o -name '*.mp4' \) "
        "-not -path '*/.thumbnails/*'"
    ).splitlines()
    return tap_notes.on_phone(path.removeprefix("./") for path in paths)


class BinWatch(threading.Thread):
    """Writes down whenever the phone's bin or the app's notes about it change. Reads a copy,
    so that the app never waits for it."""

    COPY = "/data/local/tmp/notes"

    def __init__(self):
        super().__init__(daemon=True)
        self.lines = []
        self.over = threading.Event()

    def run(self):
        while not self.over.wait(1):
            try:
                self.look()
            except (subprocess.SubprocessError, OSError):
                pass

    def look(self):
        now = sh(
            f"rm -f {self.COPY}*; for end in '' -wal -journal; do cp {DB}$end {self.COPY}$end; done 2>/dev/null; "
            "echo $(date +%T) $(find /data/media/0 -name '.trashed-*' | wc -l) in the bin, noted: "
            f"$(sqlite3 {self.COPY} 'SELECT moved, count(*), min(asked_at) FROM bin GROUP BY moved;"
            " SELECT count(*) FROM brought_back; SELECT count(*) FROM images;' 2>&1)", check=False
        ).strip()
        if not self.lines or now.split(" ", 1)[-1] != self.lines[-1].split(" ", 1)[-1]:
            self.lines.append(now)

    def end(self):
        self.over.set()
        self.join(60)
        return self.lines


def listed():
    """What the phone's own list has in the gallery."""
    rows = sh("content query --uri content://media/external/images/media --projection _data")
    return {
        row.split("/emulated/0/", 1)[1] for row in rows.splitlines() if "/emulated/0/" in row
    }


def fill(gallery, missing):
    """Copies these images to the phone."""
    part = OUT / "part"
    shutil.rmtree(part, ignore_errors=True)
    for name in missing:
        (part / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(gallery / name, part / name)

    said = [""]

    def copied():
        # Shortly after starting, the phone's storage still refuses new files.
        done = subprocess.run(["adb", "push", f"{part}/.", "/sdcard/"], capture_output=True, text=True)
        said[0] = (done.stdout + done.stderr)[-600:]
        return done.returncode == 0

    images = {name for name in missing if not name.endswith(".mp4")}
    if missing:
        try:
            wait_for("copying the images", 180, copied, 5)
        except Wrong as wrong:
            raise Wrong(f"{wrong} The phone says: {said[0]}") from None
        shutil.rmtree(part)

    def all_listed():
        sh("content call --uri content://media --method scan_volume --arg external_primary")
        return images <= listed()

    wait_for("the phone to list the images", 240, all_listed, 5)


# --- One run ------------------------------------------------------------------------------


class Run:
    def __init__(self, language, seed):
        self.language, self.seed = language, seed
        self.faults = []
        self.taps = self.drags = 0
        self.questions = collections.Counter()
        self.forgotten = set()
        self.notes = []
        self.where = ""
        self.gallery = OUT / "gallery"
        subprocess.run(
            [sys.executable, ROOT / "apps/app/tool/small_gallery.py", ROOT / "testdata", self.gallery],
            check=True,
        )
        for name in ("VID-20260912-WA0004", "VID-20261018-WA0011"):
            video = self.gallery / f"Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Video/{name}.mp4"
            video.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / "testdata/video.mp4", video)
        self.known = {str(p.relative_to(self.gallery)) for p in self.gallery.rglob("*") if p.is_file()}

    def fault(self, what, at=None):
        """Notes it, with all that is needed to try it again, and goes on."""
        if f"{self.where}: {what}" in self.faults:
            return
        self.faults.append(f"{self.where}: {what}")
        print(f"::error::{self.where}: {what}", flush=True)
        before = [t for t in tap_notes.taps(self.notes) if at is None or t.at <= at + 0.5][-20:]
        if before and before[0].x is None:
            print("  This monkey does not say where it taps.")
        elif before:
            last = at or before[-1].at
            print("  The last twenty taps before it, in seconds and pixels: "
                  + ", ".join(f"{t.at - last:.1f} ({t.x:.0f},{t.y:.0f})" for t in before))
        picture(f"fault-{len(self.faults)}")
        print(Screen(), flush=True)

    # --- The taps

    def monkey(self, seed):
        """Android's own, with this start number."""
        self.notes = notes = []
        command = ["monkey", "-s", seed, "--throttle", PAUSE, "-v", "-v", "-p", APP]
        for name in QUESTIONS:
            command += ["-p", name]
        for kind, share in MIX.items():
            command += [f"--pct-{kind}", share]
        # It goes on after a fault, so that one does not hide the next.
        command += ["--ignore-crashes", "--ignore-timeouts", "--ignore-security-exceptions", EVENTS]
        print("  adb shell", *command, flush=True)
        monkey = subprocess.Popen(
            ["adb", "shell", " ".join(map(str, command))],
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace",
        )
        slow = threading.Timer(1800, monkey.kill)
        slow.start()
        with open(OUT / f"monkey-{seed}.txt", "w", encoding="utf-8") as file:
            for line in monkey.stdout:
                notes.append((time.time(), line.rstrip()))
                file.write(f"{notes[-1][0]:.2f} {line}")
        slow.cancel()
        monkey.wait()
        if not any("Monkey finished" in line for _, line in notes):
            print("\n".join(line for _, line in notes[-15:]))
            raise Wrong("The monkey did not come to its end")

    @staticmethod
    def all_in_sight():
        """So small that nothing has to be scrolled into sight, for the buttons that are pressed
        by their names."""
        sh("settings put system font_scale 1.0; wm size 480x1280; wm density 120")
        time.sleep(2)

    def real_size(self):
        if sh("getprop ro.build.version.sdk").strip() == "30":
            # The oldest Android keeps the emulator's own small screen.
            sh("wm size reset; wm density reset")
        else:
            sh("wm size 720x1600; wm density 320")
        sh(f"settings put system font_scale {self.scale}")
        time.sleep(2)

    @staticmethod
    def open_a_shelf():
        """One that is free and has images, the good mornings if possible. The largest shelves
        stand first, so one with little left can be further down than the screen shows."""

        def there():
            nodes = [n for n in Screen().nodes if n.get("clickable") == "true"]
            for key in ("shelfGoodMorning", "shelfCopies", "shelfNotSure"):
                names = {words[key] for words in WORDS.values()}
                for node in nodes:
                    # The first one that is ready has a card of its own, "See them. ...".
                    if any(name in line for name in names for line in Screen.lines(node)):
                        tap(node)
                        return True
            return False

        wait_for("a shelf that is free and has images", 60, there)
        wait_for("the images", 60, lambda: Screen().tiles())

    @staticmethod
    def ask_to_move():
        """Up to the phone's own question."""
        # "Move to bin", or "Move 51 of 77" while more are ticked than go in one move (B77).
        some = [
            re.compile(re.sub(r"\\\{\w+\\\}", r"[\\d,]+", re.escape(words["moveSome"])))
            for words in WORDS.values() if "moveSome" in words
        ]

        def tapped():
            screen = Screen()
            node = screen.find("reviewMove") or next(
                (n for n in screen.nodes if n.get("clickable") == "true"
                 and any(s.fullmatch(line) for s in some for line in Screen.lines(n))), None)
            if node:
                tap(node)
            return bool(node)

        wait_for("the button that moves", 60, tapped)
        wait_for("the app's own question", 30, lambda: Screen().find("cancel"))
        press("reviewMove")
        wait_for("the phone's question", 60, lambda: not in_front())

    def begin(self, place):
        """Blind taps seldom find the way to the bin, so some begin beside it."""
        if place == "the first screen":
            return
        self.all_in_sight()
        to_the_shelves()
        if place != "the shelves":
            # The search may only have begun.
            wait_for("something on a shelf", 300, lambda: number(
                "SELECT count(*) FROM images WHERE shelf = 'goodMorning' AND ticked = 1;"
            ) >= 3 or number("SELECT count(*) FROM images WHERE finished = 0;") == 0, 3)
            self.open_a_shelf()
            if not Screen().count("reviewPicked"):
                tap(Screen().tiles()[0])
            self.ask_to_move()
            if place == "a full bin":
                before = look_at_images().trashed
                wait_for("images in the bin", 120, lambda: self.after_yes(
                    lambda: look_at_images().trashed > before))
                wait_for("the app to come back", 60, in_front)
                to_the_shelves()
                press("binTitle")
        self.real_size()

    def some_taps(self, seed, place):
        # It offers the other languages. A tap may have changed the app's.
        if other := first_screen().says(LANGUAGES[self.language]):
            tap(other)
        print(f"  From {place}", flush=True)
        self.begin(place)
        sh(f"rm -f {SAME}; [ ! -s {DB} ] || ln {DB} {SAME}")
        had_db = bool(sh(f"ls {SAME} 2>/dev/null"))
        before = look_at_images()
        behind = time.time() - float(sh("date +%s.%N"))
        log_from = f"{time.time() - behind:.3f}"
        watch = BinWatch()
        watch.start()
        self.monkey(seed)

        found = tap_notes.taps(self.notes)
        if not found:
            print("\n".join(line[:300] for _, line in self.notes if "arg" not in line)[:12000])
            sys.exit("::error::This monkey writes its taps in another way. See above.")
        share = TAPS if found[0].x is None else 1
        inside = round(sum(t.in_app for t in found) * share)
        outside = round(len(found) * share) - inside
        self.taps += inside
        moves = tap_notes.asked(self.notes, "create_trash_request")
        deletions = tap_notes.asked(self.notes, "create_delete_request")
        self.questions.update(trash=moves, delete=deletions)
        print(f"  {'about ' if share < 1 else ''}{inside} taps in the app and {outside} outside, "
              f"the phone asked {moves} times about the bin and {deletions} times about deleting")

        log = adb("logcat", "-d", "-v", "epoch", "-T", log_from)
        with open(OUT / f"logcat-{seed}.txt", "w", encoding="utf-8") as file:
            file.write(log)
        for fault in tap_notes.monkeys_faults(self.notes, APP):
            self.fault(fault.what, fault.at)
        for fault in tap_notes.log_faults(log.splitlines(), APP)[:30]:
            self.fault(fault.what, fault.at + behind)

        to_the_shelves()
        faults = len(self.faults)
        self.check_images(before, deletions, had_db)
        changes = watch.end()
        if len(self.faults) > faults:
            print("  What the phone had in its bin, and what the app had noted (moved, images, since when; "
                  "brought back; known):")
            print("\n".join(changes[-60:]))
            print("  The screens that came and went:")
            screens = adb("logcat", "-d", "-b", "events", "-v", "time", "-T", log_from).splitlines()
            print("\n".join([
                line[:260] for line in screens
                if re.search(r"wm_(create|finish|destroy|relaunch)|am_(proc_died|kill|crash)", line)
                and re.search(rf"{re.escape(APP)}|PermissionActivity", line)
            ][-80:]), flush=True)

    # --- What must hold afterwards

    def check_images(self, before, deletions, had_db):
        def apps_bin():
            rows = db("SELECT name FROM bin WHERE moved = 1;")
            return collections.Counter(rows)

        erased = had_db and "same" not in sh(f"[ {DB} -ef {SAME} ] && echo same")
        now = look_at_images()
        for wrong in tap_notes.lost_images(self.known, before, now, deletions):
            self.fault(wrong)
        names = lambda paths: collections.Counter(p.rsplit("/", 1)[1] for p in paths)
        self.forgotten &= now.trashed
        if erased:
            # The question before says that the app forgets what is in the bin.
            extra = names(now.trashed) - apps_bin()
            self.forgotten = {p for p in now.trashed if p.rsplit("/", 1)[1] in extra}

        def same():
            # The phone may still be moving some after the last tap.
            nonlocal now
            now = look_at_images()
            return apps_bin() == names(now.trashed - self.forgotten)

        try:
            wait_for("the same bin", 20, same, 2)
        except Wrong:
            # The answer of the phone may have come while nobody listened. The app looks again
            # when somebody opens its bin, or at the next search.
            print(f"  The app looks into the bin first. Its notes: {db('SELECT moved, count(*) FROM bin GROUP BY moved;')}")
            self.all_in_sight()
            press("binTitle")
            try:
                wait_for("the same bin", 40, same, 2)
            except Wrong:
                app, phone = apps_bin(), names(now.trashed - self.forgotten)
                self.fault(f"The app's bin is not the phone's. Only in the app's: {dict(app - phone)}. "
                           f"Only in the phone's: {dict(phone - app)}")
            self.real_size()
        if ticked := number(
            "SELECT count(*) FROM images WHERE ticked = 1 AND"
            " (shelf IN ('protected', 'devotional', 'notSure') OR source = 'camera');"
        ):
            self.fault(f"{ticked} images are ticked in advance that never should be")
        print(f"  {len(now.plain)} files in the gallery, {len(now.trashed)} in the bin, "
              f"{len(self.known) - len(now.plain) - len(now.trashed)} deleted"
              + (", and the app's data was erased" if erased else ""), flush=True)

    def walk(self):
        """The app still works, with the same data. All that fits on one screen."""
        self.notes = []
        self.all_in_sight()
        # Whatever is missing by now, so that there is something to look at.
        now = look_at_images()
        fill(self.gallery, self.known - now.plain - now.trashed)
        first_screen()
        to_the_shelves()

        def is_over():
            screen = Screen()
            if button := screen.find("scanStopped", "scanFailed") and screen.find("scanContinue", "tryAgain"):
                tap(button)
            return screen.find("scanNothingMoves", "scanNothingPicked", "nothingFound")

        wait_for("the end of the search", 1500, is_over, 3)

        def known():
            return {f"{r.split('|')[0].strip('/')}/{r.split('|')[1]}" for r in db(
                "SELECT folder, name FROM images WHERE finished = 1 AND id NOT IN (SELECT id FROM bin WHERE moved = 1);"
            )}

        names, there = known(), listed()
        if names != there:
            self.fault(f"The app does not know {len(there - names)} images, such as {sorted(there - names)[:3]}, "
                       f"and knows {len(names - there)} that are not there, such as {sorted(names - there)[:3]}")
            for name in (path.rsplit("/", 1)[1] for path in sorted(there ^ names)[:3]):
                print(f"  {name}. In the app: {db(f"SELECT * FROM images WHERE name = '{name}';")}, "
                      f"{db(f"SELECT * FROM bin WHERE name = '{name}';")}")
                print("  On the phone:", sh("content query --uri content://media/external/images/media --where "
                      f"\"_display_name='{name}'\""))
            first_screen()
            to_the_shelves()
            time.sleep(60)
            print("  After opening it again, it knows them all:", known() == listed(), flush=True)

        print("  == Everything back out of the bin")
        mine = look_at_images().trashed - self.forgotten
        press("binTitle")
        if mine:
            def right_number():
                screen = Screen()
                return len(mine) in (screen.count(k) for k in ("binHolds", "binHoldsMixed", "binHoldsVideos"))

            wait_for(f"{len(mine)} images in the bin, as on the phone", 60, right_number)
            press("binRestoreAll")
            wait_for("an empty bin", 180, lambda: self.after_yes(
                lambda: not (look_at_images().trashed - self.forgotten)))
        wait_for("the app to say that the bin is empty", 60, lambda: Screen().find("binNothing"))
        if lost := mine - look_at_images().plain:
            self.fault(f"{len(lost)} images did not come back: {sorted(lost)[:3]}")
        to_the_shelves()

        print("  == One image to the bin, and deleted for good")
        self.open_a_shelf()
        if button := Screen().find("reviewUntickAll"):
            tap(button)
        before = look_at_images()
        tap(Screen().tiles()[0])
        wait_for("one tick", 30, lambda: Screen().count("reviewPicked") == 1)
        self.ask_to_move()
        moved = lambda: look_at_images().trashed - self.forgotten
        wait_for("one image in the bin", 120, lambda: self.after_yes(lambda: len(moved()) == 1))
        one = moved()
        press("binEmptyNow")
        wait_for("an empty bin", 120, lambda: self.after_yes(lambda: not moved()))
        wait_for("the app to come back", 60, in_front)
        if before.plain - look_at_images().plain != one:
            self.fault(f"Another image than {one} is gone")
        picture(f"walk-{self.where.split(',')[1].strip().replace(' ', '-')}")

    @staticmethod
    def after_yes(ready):
        if ready():
            return True
        if not in_front():
            Screen().answer("yes")
        return False

    # --- All of it

    def text_size(self, scale, seed, wanted):
        print(f"== {LANGUAGES[self.language]}, text size {scale}", flush=True)
        self.where = f"{self.language}, text {scale}, before the taps"
        self.scale = scale
        sh(f"am force-stop {APP}; pm clear {APP}")
        # Not behind the back of the phone's storage, or it refuses new files afterwards.
        sh("cd /sdcard && rm -rf Android/media/com.whatsapp* WhatsApp Pictures Download DCIM")
        self.real_size()
        self.forgotten = set()
        fill(self.gallery, self.known)
        extra = look_at_images().plain - self.known
        if extra:
            raise Wrong(f"The phone has other images: {sorted(extra)[:3]}")
        begun, goal = self.taps, self.taps + wanted
        for turn in range(2 * (wanted // 1000 + 1)):
            if self.taps >= goal:
                break
            now = look_at_images()
            if len(now.plain) < len(self.known) // 2:
                fill(self.gallery, self.known - now.plain - now.trashed)
            self.where = f"{self.language}, text {scale}, start number {seed + turn}"
            places = ("the first screen", "the phone's question", "a full bin", "the shelves")
            self.some_taps(seed + turn, places[turn % len(places)])
        if self.taps < goal:
            raise Wrong(f"Only {self.taps - begun} taps in the app")
        self.where = f"{self.language}, text {scale}, walk after {self.taps - begun} taps"
        self.walk()


def main():
    apk, language = sys.argv[1], sys.argv[2]
    seed = int(sys.argv[3])
    wanted = int(sys.argv[4]) if len(sys.argv) > 4 else 5000
    if "1" not in (sh("getprop ro.boot.qemu").strip(), sh("getprop ro.kernel.qemu").strip()):
        sys.exit("::error::This is not an emulator.")
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    adb("install", "-r", apk, check=True)
    subprocess.run(["bash", ROOT / "tool/adb_root.sh"], check=True)
    adb("logcat", "-G", "16M")
    adb("logcat", "-c")
    # Taps shall reach the app and not the phone's own bars. The key that ends a call must not
    # turn the screen off.
    print(sh(
        "svc power stayon true; locksettings set-disabled true; wm dismiss-keyguard;"
        "settings put system screen_off_timeout 2147483647; settings put system end_button_behavior 0;"
        "cmd statusbar disable-for-setup true"
    ).strip())
    run = Run(language, seed)
    for index, scale in enumerate(("1.0", "2.0")):
        try:
            run.text_size(scale, seed + index * 100, wanted)
        except Wrong as wrong:
            run.fault(str(wrong))
    print(f"{run.taps} taps in the app, start number {seed}. The phone asked {run.questions['trash']} times "
          f"about the bin and {run.questions['delete']} times about deleting for good.")
    if run.faults:
        print("\n".join(["Not good:", *run.faults]))
        sys.exit(1)
    print("Good: no crash, no error, every image is where the app says, and the app still works.")


if __name__ == "__main__":
    main()
