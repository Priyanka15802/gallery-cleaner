#!/usr/bin/env python3
"""Measures how long a person waits after Move on a shelf of 3,000 images (B82).

On a connected emulator with the app of days_app.dart built with TIMES=true, which notes in
<<<<<<< HEAD
the phone's log what each tap leads to. Exact copies holds as many images as asked for: small
=======
the phone's log what each tap leads to. Exact copies holds twice as many images as asked for: small
>>>>>>> claude/b-82-first-week
made-up ones, each of them there twice. First without Pro, the clean of 51 and two rounds of
11, and then, with a second build of the app over the first, all the rest with Pro. Prints
the milliseconds from each tap to our question, to the turning wheel and to the phone's own
question. Deletes images, so never run it on a real phone.
Usage: move_time.py <tar of many_images.py> <apk without Pro> <apk with Pro> <new folder>
"""
import pathlib
import re
import subprocess
import sys
import time

tar, free, pro, out = map(pathlib.Path, sys.argv[1:5])
# The other script reads these when it is loaded.
sys.argv[1:] = [".", ".", str(out)]
import days_on_emulator as phone  # noqa: E402

CHATS = (
    "/sdcard/Android/media/com.whatsapp/WhatsApp/Media/WhatsApp Images",
    "/sdcard/Pictures/Telegram",
)


def times(what):
    """What the app noted since the last call."""
    time.sleep(1)
    log = phone.adb("logcat", "-d", "-s", "flutter:I")
    phone.adb("logcat", "-c")
    print(f"== {what}", flush=True)
    for line in re.findall(r"TIMES (.*)", log):
        print("   ", line, flush=True)


def open_copies():
    phone.shell(f"am start -n {phone.APP}/gallery.cleaner.app.MainActivity")
    while True:
        name, node = phone.wait(
<<<<<<< HEAD
            "welcomeButton", "permissionButton", *phone.DONE_SCAN, seconds=1800
=======
            "welcomeButton", "permissionButton", *phone.DONE_SCAN, seconds=5400
>>>>>>> claude/b-82-first-week
        )
        if name in phone.DONE_SCAN:
            break
        phone.tap(node)
    time.sleep(3)
    phone.press("shelfCopies", scroll=True)
    phone.wait("reviewPicked", seconds=120)
    time.sleep(4)
    phone.show("copies")
    times("opened Exact copies")


def move(what, ask=True):
    nodes = phone.look()
    before = phone.find(nodes, "reviewPicked")[0].words
    phone.tap(phone.move_button(nodes)[0])
    if ask:
        phone.wait("cancel", seconds=120)
        times(f"{what}: Move, until our question")
        phone.tap(phone.find(phone.look(), "reviewMove")[0])
    end = time.time() + 300
    while time.time() < end:
        nodes = phone.look()
        if phone.answer(nodes):
            continue
        if phone.find(nodes, "doneTitle"):
            break
        now = phone.find(nodes, "reviewPicked")
        if now and now[0].words != before:
            break
    times(f"{what}: until the phone's question, and until they are gone")
    phone.picture(what.replace(" ", "-"))


def main():
    if "1" not in (
        phone.shell("getprop ro.kernel.qemu").strip(),
        phone.shell("getprop ro.boot.qemu").strip(),
    ):
        sys.exit("This is not an emulator.")
    out.mkdir(parents=True, exist_ok=True)
    phone.shell("settings put system screen_off_timeout 1800000")
    phone.shell("wm size 720x1600; wm density 320; logcat -G 16M")
    phone.adb("push", str(tar), "/data/local/tmp/many.tar", check=True)
    for folder in CHATS:
        real = folder.replace("/sdcard", "/data/media/0")
        phone.shell(f"mkdir -p '{folder}' && tar -xf /data/local/tmp/many.tar -C '{real}' && restorecon -R '{real}'", check=True)
    phone.shell("content call --uri content://media --method scan_volume --arg external_primary")
    phone.say(f"the phone has {phone.images()} images")
    subprocess.run(["adb", "install", "-r", str(free)], check=True)
    phone.adb("logcat", "-c")
    open_copies()
    move("first clean of 51")
    phone.press("doneMore", scroll=True)
    time.sleep(2)
    times("back from Done")
    move("first round of 11")
    move("second round of 11", ask=False)
    subprocess.run(["adb", "install", "-r", str(pro)], check=True)
    open_copies()
    move("all the rest with Pro")


if __name__ == "__main__":
    main()
