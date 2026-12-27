"""Track C, task C30, finding 4 in docs/input/safety3.md.

Fails on 27 December 2026: app repository main 638f528, website repository
main 0a396f4.

The website's CLAUDE.md says: "The privacy page must match what the app really
does on the day it is published." The policy in the app has a section for
every part that handles the person's data. Since B41, B42 and B44, the website's
privacy page (public/privacy.html and public/hi/privacy.html) lacks two of them,
"If you tap 'Tell me when it's done'" and "One of your own photos after a
clean", and its card section does not name the card about the year.

The website repository has no tests, so this is a script. Run it with the
two repositories as arguments:

    python3 -I site_privacy_sections_check.py ../gallery-cleaner ../gallery-cleaner-site

It prints each section of the app's policy that the page lacks and exits with
1, or prints nothing and exits with 0. The website may have more sections than
the app (This website, Who is responsible); those are fine.
"""

import html
import pathlib
import re
import sys

# Small differences in wording between the app and the website.
SAME = {
    "What the store may show us": "What the stores may show us",
    "स्टोर हमें क्या दिखा सकता है": "स्टोर हमें क्या दिखा सकते हैं",
}


def plain(words: str) -> str:
    words = html.unescape(words)
    words = words.replace("\u2019", "'")
    return re.sub(r"\s+", " ", words).strip()


def app_sections(path: pathlib.Path) -> list[str]:
    return [
        plain(line[2:])
        for line in path.read_text(encoding="utf-8").splitlines()
        if line.startswith("# ")
    ]


def page(path: pathlib.Path) -> str:
    return path.read_text(encoding="utf-8")


def page_sections(text: str) -> set[str]:
    return {plain(re.sub(r"<[^>]+>", "", h)) for h in re.findall(r"<h2[^>]*>(.*?)</h2>", text, re.S)}


def main() -> int:
    app, site = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    missing = []
    for language, page_path in (("en", "public/privacy.html"), ("hi", "public/hi/privacy.html")):
        text = page(site / page_path)
        found = page_sections(text)
        for section in app_sections(app / f"apps/app/assets/privacy/{language}.txt"):
            if SAME.get(section, section) not in found:
                missing.append(f"{page_path}: no section \u201c{section}\u201d")
    english = page(site / "public/privacy.html")
    card = english.split("If you share a card", 1)[-1].split("<h2", 1)[0]
    if "year" not in card:
        missing.append("public/privacy.html: the card section does not name the card about the year")
    for line in missing:
        print(line)
    return 1 if missing else 0


if __name__ == "__main__":
    sys.exit(main())
