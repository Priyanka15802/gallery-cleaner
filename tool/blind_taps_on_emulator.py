#!/usr/bin/env python3
"""Lets Android's monkey loose on the release build of the app, on a connected emulator with
a part of the drawn gallery: thousands of blind taps, and also drags, turning the phone, going
back, leaving the app and opening it again. It may answer the phone's own questions about
photos and the bin, but opens no other app.

After every thousand taps, in blind_taps_on_emulator.py's own words:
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
START = f"{APP}/gallery.cleaner.app.MainActivity"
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


class Wrong(Exception):
    pass


def adb(*args, binary=False, check=False):
    done = subprocess.run(["adb", *args], capture_output=True, timeout=300, check=check)
    return done.stdout if binary else done.stdout.decode("utf-8", "replace").replace("\r", "")


def sh(command, **options):
    return adb("shell", command, **options)


def db(question):
    """Read only, because a file made by root would lock the app out."""
    done = subprocess.run(
        ["adb", "shell", f"[ ! -s {DB} ] || sqlite3 -readonly -separator '|' {DB}"],
        input=question.encode(), capture_output=True, timeout=60,
    )
    return done.stdout.decode("utf-8", "replace").replace("\r", "").splitlines()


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
            nodes = list(ET.fromstring(self.xml[self.xml.index("<") :]).iter("node"))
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
    sh(f"am start -W -n {START}")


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
            # Something without a No, or the home screen.
            if screen.nodes and any(p in screen.xml for p in QUESTIONS):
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

    def copied():
        # Shortly after starting, the phone's storage still refuses new files.
        return subprocess.run(["adb", "push", f"{part}/.", "/sdcard/"], capture_output=True).returncode == 0

    images = {name for name in missing if not name.endswith(".mp4")}
    if missing:
        wait_for("copying the images", 180, copied, 5)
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
        self.faults.append(f"{self.where}: {what}")
        print(f"::error::{self.where}: {what}", flush=True)
        before = [t for t in tap_notes.taps(self.notes) if at is None or t.at <= at + 0.5][-20:]
        if before:
            last = at or before[-1].at
            print("  The last twenty taps before it, in seconds and pixels: "
                  + ", ".join(f"{t.at - last:.1f} ({t.x:.0f},{t.y:.0f})" for t in before))
        picture(f"fault-{len(self.faults)}")
        print(Screen(), flush=True)

    # --- The taps

    def monkey(self, seed):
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

    def some_taps(self, seed):
        sh(f"am force-stop {APP}")
        open_app()
        # The first screen offers the other languages. A tap may have changed it.
        wait_for("the first screen", 60, lambda: Screen().find("welcomeButton"))
        if other := Screen().says(LANGUAGES[self.language]):
            tap(other)
        sh(f"rm -f {SAME}; [ ! -s {DB} ] || ln {DB} {SAME}")
        had_db = bool(sh(f"ls {SAME} 2>/dev/null"))
        before = look_at_images()
        behind = time.time() - float(sh("date +%s.%N"))
        log_from = f"{time.time() - behind:.3f}"
        self.monkey(seed)

        found = tap_notes.taps(self.notes)
        self.taps += sum(t.in_app for t in found)
        moves = tap_notes.asked(self.notes, "create_trash_request")
        deletions = tap_notes.asked(self.notes, "create_delete_request")
        self.questions.update(trash=moves, delete=deletions)
        sharing = "" if sh(f"pm list packages {APP}") else " (the app is gone)"
        print(f"  {sum(t.in_app for t in found)} taps in the app and {sum(not t.in_app for t in found)} outside, "
              f"the phone asked {moves} times about the bin and {deletions} times about deleting{sharing}")

        log = adb("logcat", "-d", "-v", "epoch", "-T", log_from)
        with open(OUT / f"logcat-{seed}.txt", "w", encoding="utf-8") as file:
            file.write(log)
        for fault in tap_notes.monkeys_faults(self.notes, APP):
            self.fault(fault.what, fault.at)
        for fault in tap_notes.log_faults(log.splitlines(), APP)[:5]:
            self.fault(fault.what, fault.at + behind)

        to_the_shelves()
        self.check_images(before, deletions, had_db)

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
        try:
            # The answer of the phone may have come while the app was closed.
            wait_for("the same bin", 60, lambda: apps_bin() == names(now.trashed - self.forgotten), 2)
        except Wrong:
            app, phone = apps_bin(), names(now.trashed - self.forgotten)
            self.fault(f"The app's bin is not the phone's. Only in the app's: {dict(app - phone)}. "
                       f"Only in the phone's: {dict(phone - app)}")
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
        sh("settings put system font_scale 1.0; wm size 480x1280; wm density 120")
        # Whatever is missing by now, so that there is something to look at.
        now = look_at_images()
        fill(self.gallery, self.known - now.plain - now.trashed)
        sh(f"am force-stop {APP}")
        to_the_shelves()

        def is_over():
            screen = Screen()
            if button := screen.find("scanStopped", "scanFailed") and screen.find("scanContinue", "tryAgain"):
                tap(button)
            return screen.find("scanNothingMoves", "scanNothingPicked", "nothingFound")

        wait_for("the end of the search", 1500, is_over, 3)
        names = {f"{r.split('|')[0].strip('/')}/{r.split('|')[1]}" for r in db(
            "SELECT folder, name FROM images WHERE finished = 1 AND id NOT IN (SELECT id FROM bin WHERE moved = 1);"
        )}
        there = listed()
        if names != there:
            self.fault(f"The app does not know {len(there - names)} images, such as {sorted(there - names)[:3]}, "
                       f"and knows {len(names - there)} that are not there, such as {sorted(names - there)[:3]}")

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
        shelf = next((key for shelf, key in (
            ("goodMorning", "shelfGoodMorning"), ("copies", "shelfCopies"), ("notSure", "shelfNotSure"),
        ) if number(f"SELECT count(*) FROM images WHERE shelf = '{shelf}';")), None)
        if not shelf:
            raise Wrong("No shelf that is free has an image")
        press(shelf)
        wait_for("the images", 60, lambda: Screen().tiles())
        if button := Screen().find("reviewUntickAll"):
            tap(button)
        before = look_at_images()
        tap(Screen().tiles()[0])
        wait_for("one tick", 30, lambda: Screen().count("reviewPicked") == 1)
        press("reviewMove")
        wait_for("the app's own question", 30, lambda: Screen().find("cancel"))
        press("reviewMove")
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
        sh(f"am force-stop {APP}; pm clear {APP}")
        sh("cd /data/media/0 && rm -rf Android/media/com.whatsapp* WhatsApp Pictures/* Download/* DCIM/*")
        sh("wm size 720x1600; wm density 320")
        if sh("getprop ro.build.version.sdk").strip() == "30":
            # The oldest Android keeps the emulator's own small screen.
            sh("wm size reset; wm density reset")
        sh(f"settings put system font_scale {scale}")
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
            self.some_taps(seed + turn)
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
