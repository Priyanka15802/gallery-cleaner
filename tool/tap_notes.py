"""Reads what blind_taps_on_emulator.py writes down: Android's monkey, the phone's log, and
the names of the images on the phone. Knows nothing about a phone itself, so that
blind_taps_test.py can try it."""
import collections
import re

Fault = collections.namedtuple("Fault", "at what")
Tap = collections.namedtuple("Tap", "at x y in_app")

_POINTER = re.compile(r":Sending (?:Touch|Pointer) \(ACTION_(\w+)\): .*?0:\(([-\d.]+),([-\d.]+)\)")
_KEY = re.compile(r":Sending Key \(ACTION_DOWN\): \d+\s+// KEYCODE_(\w+)")
_LOG = re.compile(r"^\s*(\d+\.\d+)\s+(\d+)\s+\d+\s+([VDIWEF])\s+(.*?)\s*: (.*)$")
# From Android 17 on, the bin has a folder of its own.
_TRASHED = re.compile(r"^(\./)?(?:\.trash-storage/)?(.*/)?\.trashed-\d+-")
# The engine of Flutter says the first at every start. The second comes from the emulator's
# graphics when the app leaves the screen: an error whose name is "Success".
_HARMLESS = re.compile(r"\[(IMPORTANT|INFO|WARNING):|EGL Error: Success \(12288\)")


def taps(notes):
    """Every tap among the lines of the monkey, given as (seconds, line). A finger that
    moves is no tap. After the home key taps go nowhere, until the app is opened again.

    From Android 16 on, the monkey is silent about fingers, and only writes the pause after
    each. Then these are the pauses that belong to nothing else: taps and drags, without x
    and y."""
    found, down, in_app = [], None, True
    silent = not any(_POINTER.search(line) for _, line in notes)
    other = True
    for at, line in notes:
        if silent and line.startswith("Sleeping for"):
            if not other:
                found.append(Tap(at, None, None, in_app))
            other = False
        elif re.match(r":(Sending|Switch)", line):
            other = True
        if match := _POINTER.search(line):
            action = match[1]
            if action == "DOWN":
                down = Tap(at, float(match[2]), float(match[3]), in_app)
            elif action == "UP" and down:
                found.append(down)
                down = None
            else:
                down = None
        elif match := _KEY.search(line):
            if match[1] == "HOME":
                in_app = False
        elif ":Switch:" in line:
            in_app = True
    return found


def monkeys_faults(notes, app):
    """What the monkey itself noticed."""
    return [
        Fault(at, line.strip())
        for at, line in notes
        if re.search(rf"// (CRASH|NOT RESPONDING): {re.escape(app)}\b", line)
    ]


def log_faults(lines, app):
    """Crashes, "isn't responding" and Flutter errors of the app in `logcat -v epoch`."""
    faults = []
    crash = None
    for line in lines:
        if not (match := _LOG.match(line)):
            continue
        at, pid, level, tag, words = float(match[1]), match[2], match[3], match[4], match[5]
        if tag == "AndroidRuntime" and "FATAL EXCEPTION" in words:
            crash = (pid, at)
        elif crash and tag == "AndroidRuntime" and pid == crash[0]:
            if re.search(rf"Process: {re.escape(app)}\b", words):
                faults.append(Fault(at, "The app crashed"))
            elif faults and faults[-1].what == "The app crashed" and faults[-1].at >= crash[1]:
                faults[-1] = Fault(faults[-1].at, f"The app crashed: {words}")
                crash = None
        elif "Fatal signal" in words and re.search(
            # The phone cuts long names and keeps the end.
            rf"pid \d+ \(\S*{re.escape(app[-12:])}\)", words
        ):
            faults.append(Fault(at, words))
        elif tag == "ActivityManager" and re.search(rf"\bANR in {re.escape(app)}\b", words):
            faults.append(Fault(at, words))
        elif tag == "flutter" and words.strip() and not _HARMLESS.search(words):
            if faults and re.match(r"#\d+ |<asynchronous", words):
                # Where it happened belongs to the error before it.
                faults[-1] = Fault(faults[-1].at, f"{faults[-1].what}\n    {words}")
            else:
                faults.append(Fault(at, f"Flutter says: {words}"))
        elif tag == "SQLiteLog" and re.search(r"corrupt|malformed", words):
            faults.append(Fault(at, words))
    return faults


def asked(notes, question):
    """How often the phone began to ask this: create_trash_request or create_delete_request."""
    return sum("Allowing start" in line and question in line for _, line in notes)


Phone = collections.namedtuple("Phone", "plain trashed")


def on_phone(paths):
    """Sorts the paths of all files into those in the gallery and those in the phone's bin,
    both by the name they have in the gallery."""
    plain, trashed = set(), set()
    for path in paths:
        name = _TRASHED.sub(lambda m: (m[1] or "") + (m[2] or ""), path, count=1)
        (plain if name == path else trashed).add(name)
    return Phone(plain, trashed)


def lost_images(known, before, now, deletions):
    """What is wrong with the images after some taps. `known` are the ones that were on the
    phone at first, `deletions` how often the phone asked to delete some for good."""
    faults = []
    if new := sorted((now.plain | now.trashed) - known):
        faults.append(f"{len(new)} files have a name that no image had: {new[:3]}")
    if twice := sorted(now.plain & now.trashed):
        faults.append(f"{len(twice)} are in the gallery and in the bin: {twice[:3]}")
    gone = (before.plain | before.trashed) - now.plain - now.trashed
    if gone and not deletions:
        faults.append(f"{len(gone)} are gone, and the phone never asked: {sorted(gone)[:3]}")
    camera = sorted(n for n in now.trashed | gone if n.startswith("DCIM/Camera/"))
    if camera:
        faults.append(f"{len(camera)} photos from the camera were moved: {camera[:3]}")
    return faults


def count_in(words, line):
    """The number that `line` says, if it is this text of the app in any of its forms, such as
    "{count, plural, =1{1 image is ...} other{{number} images are ...}}". Otherwise None."""
    forms = re.findall(r"(?:=(\d+)|other)\{((?:[^{}]|\{\w+\})*)\}", words) or [("", words)]
    for exactly, form in forms:
        pattern = re.escape(form).replace(re.escape("{number}"), r"(\d[\d,]*)", 1)
        pattern = re.sub(r"\\\{\w+\\\}", ".+?", pattern)
        if match := re.fullmatch(pattern, line):
            return int(exactly) if exactly else int(match[1].replace(",", ""))
    return None
