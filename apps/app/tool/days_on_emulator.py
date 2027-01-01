#!/usr/bin/env python3
"""Lives with the real app for two weeks and a bit on a connected emulator.

The phone's clock starts on 8 January 2027 and moves on day by day. Every day brings new
images (days_gallery.py), on most days somebody opens the app, on some they clear a shelf,
and at night the phone does what phones do while they charge: the daily look for a
reminder, and emptying the bin of what has been there for 30 days. Every screen is a
picture in the given folder, and all its words go to the log.

It ends with 1 when a rule is broken: two cards at once on Done, one's own photo twice in a
day, the question for a rating too early or again, a reminder on a wrong day, or bin and
numbers that do not agree. The other questions of task B59 need eyes.

Install the app from days_app.dart first, and draw the test gallery and the days. Changes
the clock and deletes images, so never run it on a real phone.

With --week it lives the first week of January instead, from the evening of 1 January on a
phone full of New Year forwards (days_gallery.py --week), and then the days around Lohri,
Makar Sankranti and Pongal (B82). With --hindi the app speaks Hindi.
Usage: days_on_emulator.py <first gallery> <days> <new folder for pictures>
           [--pro] [--week] [--hindi]
"""
import collections
import csv
import datetime
import json
import pathlib
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET

ROOT = pathlib.Path(__file__).resolve().parents[3]
APP = json.loads((ROOT / "brand/brand.json").read_text())["appId"]
LANGUAGE = "hi" if "--hindi" in sys.argv else "en"
WORDS = json.loads((ROOT / f"apps/app/lib/l10n/app_{LANGUAGE}.arb").read_text())
REMINDER_JOB = 21320  # JOB in Reminders.kt
NOTHING = re.search(r"=0\{([^}]*)\}", WORDS["reviewPicked"]).group(1)

first, days, out = map(pathlib.Path, sys.argv[1:4])
pro = "--pro" in sys.argv[4:]
week = "--week" in sys.argv[4:]
wrong = []


def adb(*words, check=False, raw=False):
    done = subprocess.run(["adb", *words], capture_output=True, timeout=600)
    if check and done.returncode:
        sys.exit(f"adb {words}: {done.stderr.decode()}")
    return done.stdout if raw else done.stdout.decode(errors="replace").replace("\r", "")


def shell(command, **more):
    return adb("shell", command, **more)


def say(words):
    print(f"DAYS {words}", flush=True)


def broken(words):
    wrong.append(words)
    print(f"::error::{words}", flush=True)


# --- The screen -----------------------------------------------------------------


class Node:
    def __init__(self, node):
        self.words = node.get("content-desc") or node.get("text") or ""
        self.left, self.top, self.right, self.bottom = map(
            int, re.findall(r"-?\d+", node.get("bounds"))
        )
        self.package = node.get("package", "")
        self.can_tap = node.get("clickable") == "true"
        self.is_on = node.get("checked") == "true"


def look():
    """What can be read on the screen now."""
    for _ in range(20):
        said = shell("uiautomator dump /sdcard/screen.xml && cat /sdcard/screen.xml")
        if "<hierarchy" in said:
            try:
                root = ET.fromstring(said[said.index("<hierarchy") : said.rindex(">") + 1])
                return [Node(n) for n in root.iter("node")]
            except ET.ParseError:
                pass
        time.sleep(0.5)
    return []


def pattern(name):
    """A name in app_en.arb, or the words themselves, as something to look for."""
    words = WORDS.get(name, name)
    plural = re.fullmatch(r"\{count, plural, (.*)\}", words)
    kinds = re.findall(r"=?\w+\{((?:[^{}]|\{\w+\})*)\}", plural.group(1)) if plural else [words]
    return re.compile(
        "|".join(".+?".join(map(re.escape, re.split(r"\{\w+\}", k))) for k in kinds)
    )


def find(nodes, name):
    looks_like = pattern(name)
    found = [n for n in nodes if any(looks_like.fullmatch(x) for x in n.words.split("\n"))]
    # Android reads some sentences out as one.
    found = found or [n for n in nodes if looks_like.search(n.words)]
    # A heading can say the same as a button.
    return sorted(found, key=lambda n: not n.can_tap)


def tap(node):
    shell(f"input tap {(node.left + node.right) // 2} {(node.top + node.bottom) // 2}")
    time.sleep(1.2)


def swipe(start, end):
    shell(f"input swipe 360 {start} 360 {end} 400")
    time.sleep(0.8)


def answer(nodes):
    """Says yes when the phone itself asks. True when it did."""
    if any(n.package == APP for n in nodes):
        return False
    for words in ("allow all", "allow", "move to trash", "move to bin", "restore", "delete"):
        for n in nodes:
            if n.can_tap and n.words.strip().lower() == words:
                tap(n)
                return True
    return False


def wait(*names, seconds=60, scroll=False):
    """Until one of these is on the screen. Returns its name and where it is."""
    end = time.time() + seconds
    turn = 0
    while True:
        nodes = look()
        for name in names:
            found = find(nodes, name)
            if found:
                return name, found[0]
        if time.time() > end:
            picture("not-found")
            read(nodes)
            raise SystemExit(f"None of {names} appeared on {today}.")
        if not answer(nodes) and scroll:
            turn += 1
            if turn % 8 < 5:
                swipe(1150, 650)
            else:
                swipe(500, 1400)
        time.sleep(0.4)


def press(name, **more):
    node = wait(name, **more)[1]
    # At the very edge of the screen a tap would go to the phone's own buttons.
    if node.bottom > 1560 and more.get("scroll"):
        swipe(1000, 700)
        node = wait(name, **more)[1]
    tap(node)


count = 0


def picture(name):
    global count
    count += 1
    file = out / f"{'pro' if pro else LANGUAGE if week else 'free'}-{count:03}-{today:%m%d}-{name}.png"
    file.write_bytes(adb("exec-out", "screencap", "-p", raw=True))
    say(f"picture {file.stem}")


def read(nodes=None):
    nodes = look() if nodes is None else nodes
    lines = [" / ".join(n.words.split("\n")) for n in nodes if n.words]
    for line in lines:
        print("     ", line)
    return lines


def show(name):
    picture(name)
    nodes = look()
    read(nodes)
    return nodes


# --- The phone ------------------------------------------------------------------

today = datetime.date(2027, 1, 8)


def clock(day, hour, minute=0):
    global today
    today = datetime.date.fromisoformat(day)
    shell(f"date {today:%m%d}{hour:02}{minute:02}{today:%Y}.00", check=True)
    now = shell("date +%Y-%m-%dT%H:%M").strip()
    if not now.startswith(day):
        raise SystemExit(f"The phone says {now} instead of {day}.")
    shell("am broadcast -a android.intent.action.TIME_SET >/dev/null 2>&1")


def images():
    return shell(
        "content query --uri content://media/external/images/media --projection _id"
    ).count("Row:")


def arrive(folder):
    """New images come in, as if from the chat app and the camera."""
    if not folder.exists():
        return
    before = images()
    more = sum(1 for f in folder.rglob("*") if f.is_file())
    for _ in range(12):
        done = subprocess.run(["adb", "push", f"{folder}/.", "/sdcard/"], capture_output=True)
        if done.returncode == 0:
            break
        time.sleep(5)
    for _ in range(30):
        shell("content call --uri content://media --method scan_volume --arg external_primary")
        if images() >= before + more:
            break
        time.sleep(2)
    say(f"{today}: {more} images arrived, the phone has {images()}")


def notices():
    said = shell("dumpsys notification --noredact")
    found = []
    for block in said.split("NotificationRecord(")[1:]:
        if f"pkg={APP}" in block.split("\n")[0]:
            text = re.search(r"android\.text=\w+ \((.*)\)", block)
            found.append(text.group(1) if text else "?")
    return sorted(set(found))


told = []


def night(day):
    """At two in the night before this day, on the charger."""
    clock(day, 2)
    shell("cmd deviceidle unforce; content call --uri content://media --method run_idle_maintenance")
    jobs = shell(f"dumpsys jobscheduler {APP}")
    if "FestivalCheckService" in jobs:
        shell(f"cmd jobscheduler run -f {APP} {REMINDER_JOB}")
        time.sleep(12)
        tell(notices())


def tell(found):
    """Notes a notice that was not there the night before."""
    if not found or told and told[-1][1] == found:
        return
    told.append((today, found))
    say(f"{today}: the phone says {found}")
    shell("cmd statusbar expand-notifications")
    time.sleep(2)
    picture("notice")
    shell("cmd statusbar collapse")


# --- The person -----------------------------------------------------------------

DONE_SCAN = ("scanNothingMoves", "scanNothingPicked", "nothingFound")
cleans = 0
asked = 0
own_photo_on = set()
in_bin = 0


def open_app(day, hour, afresh=True, why=""):
    """Opens it from the home screen. Afresh, unless Android still has it from last time."""
    clock(day, hour)
    say(f"--- {day}, {hour}:00, opens the app {'afresh' if afresh else 'which was still there'} {why}")
    if afresh:
        for _ in range(10):
            shell(f"am kill {APP}")
            if not shell(f"pidof {APP}").strip():
                break
            time.sleep(1)
        else:
            say("Android did not close the app")
    shell(f"am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n {APP}/gallery.cleaner.app.MainActivity")
    time.sleep(1.5)
    picture("first-moment")


def see_shelves(name="shelves"):
    began = time.time()
    if wait("welcomeButton", *DONE_SCAN, "scanStop")[0] == "welcomeButton":
        press("welcomeButton")
    wait(*DONE_SCAN, seconds=1200)
    say(f"search over after about {time.time() - began:.0f} s")
    time.sleep(1)
    show(name)
    swipe(1300, 400)
    swipe(1300, 400)
    show(f"{name}-further-down")
    top()


def top():
    for _ in range(4):
        swipe(400, 1400)


def leave():
    shell("input keyevent KEYCODE_HOME")
    time.sleep(1)


def back():
    shell("input keyevent KEYCODE_BACK")
    time.sleep(1.2)


def clear(shelf):
    """Moves what is ticked on this shelf to the bin, and goes back to the shelves."""
    global cleans, asked, in_bin
    top()
    press(shelf, scroll=True)
    time.sleep(1.5)
    nodes = show(shelf)
    ticked = find(nodes, "reviewPicked")
    say(f"{shelf}: {ticked[0].words if ticked else 'no count'}")
    move = move_button(nodes)
    if not move or (ticked and NOTHING in ticked[0].words):
        say("nothing to move")
        back()
        return
    # A person looks at them for a while. The own photo is looked for meanwhile.
    time.sleep(12)
    more = bool(find(nodes, "moveSome"))
    if more and pro:
        broken(f"{today}: with Pro the button says {move[0].words}")
    tap(move[0])
    wait("cancel")
    if cleans == 0:
        picture("question")
    tap(find(look(), "reviewMove")[0])
    before = ticked[0].words if ticked else None
    if cleans == 0:
        wait("doneTitle", seconds=120)
        if find(look(), "doneMore"):
            time.sleep(1.5)
            show("done-and-more")
            swipe(1100, 500)
            show("done-and-more-further-down")
            press("doneMore", scroll=True)
            before = None
    rounds = 1 + the_rest(before)
    say(f"{shelf}: {rounds} moves")
    time.sleep(1.5)
    cleans += 1
    nodes = show("done")
    swipe(1100, 500)
    more = show("done-further-down")
    seen = [
        card
        for card in ("doneProTitle", "ratingYes", "keptTitle")
        if find(nodes + more, card)
    ]
    say(f"clean {cleans} on {today}: {seen or 'no card'}")
    if len(seen) > 1:
        broken(f"{today}: two cards at once on Done: {seen}")
    if "ratingYes" in seen:
        asked += 1
        if cleans < 3 or asked > 1:
            broken(f"{today}: asked for a rating after clean {cleans}, for time {asked}")
    if "keptTitle" in seen:
        if today in own_photo_on:
            broken(f"{today}: an own photo twice on one day")
        own_photo_on.add(today)
    if "doneProTitle" in seen and (pro or cleans > 1 or rounds > 1):
        broken(f"{today}: the card for Pro after clean {cleans}")
    press("backToShelves", scroll=True)
    time.sleep(1.5)
    show("shelves-after")


def move_button(nodes):
    """Move to bin, or "Move 11 of 342" while more are ticked than go in one move."""
    return [n for n in find(nodes, "moveSome") if n.can_tap] or find(nodes, "reviewMove")


def the_rest(before):
    """The next ones, one tap and the phone's own question each time, until Done says that all
    of them are in the bin. Returns how many moves that took."""
    rounds = 0
    end = time.time() + 600
    while time.time() < end:
        nodes = look()
        if answer(nodes):
            continue
        if find(nodes, "doneTitle") and not find(nodes, "doneMore"):
            return rounds
        ticked = find(nodes, "reviewPicked")
        # Only when the last ones are gone from the screen.
        if ticked and ticked[0].words != before and (move := move_button(nodes)):
            before = ticked[0].words
            rounds += 1
            if rounds == 1:
                picture("next-round")
            tap(move[0])
        time.sleep(0.5)
    raise SystemExit(f"The moves on {today} do not end.")


def bin_page():
    top()
    press("binTitle")
    time.sleep(1.5)
    nodes = show("bin")
    back()
    text = find(nodes, "binHolds")
    number = int(re.match(r"[\d,]+", text[0].words).group().replace(",", "")) if text else 0
    trashed = int(shell("find /data/media/0/ -name '.trashed-*' | wc -l").strip() or 0)
    say(f"the bin page says {number}, the phone has {trashed} in its bin")
    if number != trashed:
        broken(f"{today}: the bin page says {number}, the phone has {trashed}")
    if number and not find(nodes, "binHintPick"):
        broken(f"{today}: the bin page does not show its images")
    return number


def remind_me():
    top()
    press("settingsTitle")
    time.sleep(1)
    press("remindersTitle", scroll=True)
    time.sleep(2)
    # From Android 13 on, the phone asks.
    for _ in range(3):
        answer(look())
    show("settings")
    back()


def live():
    arrive(first)
    arrive(days / "before")
    say(f"--- With{'' if pro else 'out'} Pro")
    open_app("2027-01-08", 19, why="for the first time")
    press("welcomeButton")
    press("permissionButton")
    wait("shelvesTitle")
    see_shelves()
    clear("shelfGoodMorning")
    if pro:
        clear("shelfFestivals")
    remind_me()
    leave()

    def day(date, *does, hour=19):
        night(date)
        clock(date, 8)
        arrive(days / date)
        for step in does:
            try:
                step(date, hour)
            except SystemExit as lost:
                # The other days are worth seeing too.
                broken(str(lost))
                shell(f"am kill {APP}")
                leave()

    def only_look(date, hour):
        open_app(date, hour)
        see_shelves()
        leave()

    def look_warm(date, hour):
        open_app(date, hour, afresh=False)
        see_shelves()
        leave()

    def clean(*shelves):
        def run(date, hour):
            open_app(date, hour)
            see_shelves()
            for shelf in shelves:
                clear(shelf)
            leave()

        return run

    day("2027-01-09", only_look)
    day("2027-01-10", clean("shelfGoodMorning"))
    day("2027-01-11", look_warm)
    day("2027-01-12", clean("shelfGoodMorning", *(["shelfQuotes"] if pro else ["shelfCopies"])))
    day("2027-01-13")
    day("2027-01-14", only_look)
    day("2027-01-15", clean("shelfGoodMorning", *(["shelfFestivals"] if pro else [])))
    # Four days away.
    for date in ("2027-01-16", "2027-01-17", "2027-01-18", "2027-01-19"):
        day(date)
    day("2027-01-20", clean("shelfGoodMorning"))
    day("2027-01-21", only_look)
    # Once more on the same evening, when nothing is new.
    only_look("2027-01-21", 21)
    day("2027-01-25")
    day("2027-01-26", only_look)
    for date in ("2027-01-27", "2027-01-28", "2027-01-29"):
        day(date)
    clean(*(["shelfGoodMorning", "shelfFestivals"] if pro else ["shelfGoodMorning"]))(
        "2027-01-29", 19
    )

    # The first images have been in the bin for 30 days on 7 February.
    def bin_day(date, hour):
        open_app(date, hour)
        see_shelves()
        held.append(bin_page())
        leave()

    held = []
    day("2027-02-06", bin_day)
    for date in ("2027-02-07", "2027-02-08"):
        day(date)
    day("2027-02-09", bin_day)
    say(f"in the bin before and after 30 days: {held}")
    if len(held) < 2 or held[1] >= held[0]:
        broken("The phone did not empty its bin after 30 days, so day 31 was not seen.")

    say(f"cleans: {cleans}, asked for a rating: {asked}, own photo on: {sorted(map(str, own_photo_on))}")
    say(f"reminders: {[(str(d), t) for d, t in told]}")
    if asked != 1:
        broken(f"The question for a rating came {asked} times")
    # None after Republic Day, because the person looks that evening and 15 come after it.
    if [str(d) for d, _ in told] != ["2027-01-18"]:
        broken("One reminder should have come, on 18 January")


# --- The first week of January ---------------------------------------------------


def live_week():
    with open(days / "plan.csv", encoding="utf-8") as file:
        plan = list(csv.DictReader(file))
    with open(ROOT / "testdata/labels.csv", encoding="utf-8") as file:
        labels = {row["path"]: row for row in csv.DictReader(file)}
    kinds = collections.Counter(
        labels[path]["shelf"]
        for path in (str(f.relative_to(first)) for f in first.rglob("*") if f.is_file())
        if path in labels and labels[path]["date"].startswith("2026")
    )
    say(f"from the test gallery, of 2026: {dict(kinds)}")
    for day, n in sorted(collections.Counter((r["day"], r["festival"]) for r in plan).items()):
        say(f"drawn for {day}: {n}")

    # Everything came on its own day, so the phone was there before the app.
    clock("2026-12-27", 20)
    arrive(first)
    arrive(days / "before")
    for date in ("2026-12-28", "2026-12-29", "2026-12-30", "2026-12-31", "2027-01-01"):
        clock(date, 18, 30)
        arrive(days / date)

    say("--- Day 1")
    open_app("2027-01-01", 19, why="for the first time")
    wait("welcomeButton")
    picture("welcome")
    press("welcomeButton")
    wait("permissionButton")
    show("permission")
    press("permissionButton")
    for i in range(3):
        wait("shelvesTitle")
        picture(f"searching-{i}")
        time.sleep(8)
    search_over("shelves")
    first_clean()
    see_bin(bring_back=True)
    remind_me()
    see_year()
    open_shelf("shelfFestivals", "festivals-once-more")
    back()
    leave()

    def day(date, *does, hour=19):
        try:
            night(date)
            # The notice that waited for the morning.
            clock(date, 9)
            run_job(MORNING_JOB)
            tell(notices())
            clock(date, 18)
            arrive(days / date)
            if does:
                open_app(date, hour)
                search_over("shelves")
            for step in does:
                step()
        except SystemExit as lost:
            broken(str(lost))
        shell(f"am kill {APP}")
        leave()

    def look_on():
        open_shelf("shelfFestivals", "festivals")
        back()

    def clean(shelf):
        return lambda: clear(shelf)

    day("2027-01-02", look_on, clean("shelfGoodMorning"), see_year)
    # Whoever looks on the evening of the 3rd has nothing new the next morning, and gets no
    # notice. Whoever does not is told once (B82).
    day("2027-01-03", *(() if LANGUAGE == "hi" else (look_on, see_year)))
    day("2027-01-04")
    day("2027-01-05", clean("shelfFestivals"), see_bin)
    day("2027-01-06")
    day("2027-01-07", look_on, see_year, see_bin)
    # Nothing between, and the phone is switched on again in the days of Lohri.
    day("2027-01-13")
    day("2027-01-14", look_on)
    day("2027-01-15")
    day("2027-01-16", look_on)
    for date in ("2027-01-17", "2027-01-18", "2027-01-19"):
        day(date)
    say(f"notices: {[(str(d), t) for d, t in told]}")
    on = [str(d) for d, _ in told]
    if on != ["2027-01-04", "2027-01-18"][0 if LANGUAGE == "hi" else 1 :]:
        broken(f"notices came on {on}")


MORNING_JOB = 21323  # MORNING_JOB in Reminders.kt


def run_job(job):
    if f"/{job}:" in shell(f"dumpsys jobscheduler {APP}").replace("#u0a", "/u0a"):
        say(f"job {job} is waiting")
    shell(f"cmd jobscheduler run -f {APP} {job}")
    time.sleep(12)


def search_over(name):
    """The whole of Your forwards, from the top to its end."""
    began = time.time()
    if wait("welcomeButton", *DONE_SCAN, "scanStop")[0] == "welcomeButton":
        picture("welcome-back")
        press("welcomeButton")
    wait(*DONE_SCAN, seconds=3000)
    say(f"search over after about {time.time() - began:.0f} s")
    time.sleep(2)
    down(name)


def down(name, most=6):
    """A picture of each part of the page, until it does not move any more."""
    last = None
    for part in range(1, most + 1):
        nodes = look()
        words = [n.words for n in nodes if n.package == APP and n.words]
        if words == last:
            break
        picture(f"{name}-{part}")
        read(nodes)
        last = words
        swipe(1250, 550)
    for _ in range(most):
        swipe(400, 1500)


def open_shelf(shelf, name):
    top()
    press(shelf, scroll=True)
    time.sleep(2)
    down(name, most=3)


def first_clean():
    """The first clean of 51 and one round of 11."""
    global cleans, asked
    open_shelf("shelfFestivals", "festivals")
    move = move_button(look())
    say(f"the first button says {move[0].words}")
    tap(move[0])
    wait("cancel")
    show("question")
    tap(find(look(), "reviewMove")[0])
    time.sleep(1)
    picture("the-phones-question")
    wait("doneTitle", seconds=120)
    time.sleep(2)
    down("done", most=3)
    press("doneMore", scroll=True)
    time.sleep(2)
    nodes = show("the-rest")
    before = find(nodes, "reviewPicked")[0].words
    tap(move_button(nodes)[0])
    end = time.time() + 60
    while time.time() < end:
        nodes = look()
        now = find(nodes, "reviewPicked")
        if not answer(nodes) and now and now[0].words != before:
            break
    show("after-a-round")
    cleans += 1
    back()
    wait("shelvesTitle")
    time.sleep(1)
    down("shelves-after")


def see_bin(bring_back=False):
    bin_page()
    if not bring_back:
        return
    top()
    press("binTitle")
    time.sleep(1.5)
    node = wait("binImage", scroll=True)[1]
    tap(node)
    show("bin-one-picked")
    press("binRestoreSome", scroll=True)
    wait("binRestored", seconds=60)
    time.sleep(1)
    show("bin-one-back")
    back()
    bin_page()


def see_year():
    top()
    name = WORDS["yearTitle"].replace("{year}", "2026")
    press(name, scroll=True)
    time.sleep(1.5)
    down("year", most=2)
    back()


def main():
    if "1" not in (
        shell("getprop ro.kernel.qemu").strip(),
        shell("getprop ro.boot.qemu").strip(),
    ):
        sys.exit("This is not an emulator.")
    out.mkdir(parents=True, exist_ok=True)
    shell("settings put global auto_time 0")
    shell("settings put global auto_time_zone 0")
    # Tells every app too, also the clock at the top of the screen.
    shell("cmd alarm set-timezone Asia/Kolkata")
    shell("setprop persist.sys.timezone Asia/Kolkata")
    shell("settings put system screen_off_timeout 1800000")
    shell("wm size 720x1600")
    shell("wm density 320")
    shell("logcat -G 16M")
    clock("2027-01-08", 10)
    try:
        live_week() if week else live()
    finally:
        (out / "logcat.txt").write_text(adb("logcat", "-d"))
    crash = re.findall(r"FATAL EXCEPTION.*\n.*", (out / "logcat.txt").read_text())
    for line in crash:
        if APP in line:
            broken(line)
    say("Broken rules: " + ("; ".join(wrong) or "none"))
    sys.exit(1 if wrong else 0)


if __name__ == "__main__":
    main()
