#!/usr/bin/env python3
"""Reads the app's screen for a script that uses the app like a person.

With a screen from `uiautomator dump` on standard input:
  app_screen.py find <words>    prints where to tap. Words ending in * are a beginning.
  app_screen.py beside <words>  the same for the next button to the right of these words.
  app_screen.py tiles <words>   one line for each image that can be ticked.
  app_screen.py tile <words>    the first of them.
  app_screen.py is_on <words>   whether this switch or choice is on.
  app_screen.py all             everything that can be read.
Ends with 1 when it is not there.

With a file of the app's words:
  app_screen.py say <app_en.arb> <name> [number]
"""
import json
import re
import sys
import xml.etree.ElementTree as ET


def say(path, name, number=None):
    with open(path, encoding="utf-8") as file:
        words = json.load(file)[name]
    if number is not None:
        part = r"\{((?:[^{}]|\{[^{}]*\})*)\}"
        kind = "=1" if number == "1" and "=1{" in words else "other"
        words = re.search(kind + part, words).group(1).replace("{number}", number)
    # What only the app can fill in, such as a price or a size.
    if "{" not in words:
        return words
    beginning = words.split("{")[0]
    if not beginning:
        sys.exit(f"{name} has no words of its own at the beginning.")
    return beginning + "*"


class Node:
    def __init__(self, node):
        self.words = (node.get("content-desc") or node.get("text") or "").split("\n")
        self.left, self.top, self.right, self.bottom = map(
            int, re.findall(r"-?\d+", node.get("bounds"))
        )
        self.can_tap = node.get("clickable") == "true"
        self.can_tick = node.get("checkable") == "true"
        self.is_on = node.get("checked") == "true"

    def says(self, words, lines):
        if words.endswith("*"):
            return any(line.startswith(words[:-1]) for line in self.words[:lines])
        return words in self.words[:lines]

    def spot(self):
        return f"{(self.left + self.right) // 2} {(self.top + self.bottom) // 2}"


def main():
    do, args = sys.argv[1], sys.argv[2:]
    if do == "say":
        print(say(*args))
        return 0
    screen = sys.stdin.read()
    try:
        nodes = [Node(n) for n in ET.fromstring(screen[screen.index("<") :]).iter("node")]
    except (ValueError, ET.ParseError):
        return 1
    if do == "all":
        for node in nodes:
            if any(node.words):
                print("  ", " | ".join(node.words), "(on)" if node.is_on else "")
        return 0
    # The first line is the name. Android reads some sentences out as one, so then any line.
    found = [n for n in nodes if n.says(args[0], 1)] or [n for n in nodes if n.says(args[0], None)]
    if do == "is_on":
        return 0 if any(n.is_on for n in found) else 1
    if do in ("tile", "tiles"):
        spots = [n.spot() for n in found if n.can_tick][: 1 if do == "tile" else None]
    elif do == "beside" and found:
        here = found[0]
        middle = (here.top + here.bottom) / 2
        right = [n for n in nodes if n.can_tap and n.left >= here.right and n.top < middle < n.bottom]
        spots = [n.spot() for n in sorted(right, key=lambda n: n.left)[:1]]
    else:
        # A heading can say the same as a button.
        spots = [n.spot() for n in sorted(found, key=lambda n: not n.can_tap)[:1]]
    print("\n".join(spots))
    return 0 if spots else 1


if __name__ == "__main__":
    sys.exit(main())
