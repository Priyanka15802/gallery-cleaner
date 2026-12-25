#!/usr/bin/env python3
"""Finds words of the app on an Android screen.

Reads the screen from `uiautomator dump` on standard input and prints where to
tap. Ends with 1 when the words are not there.
Without words, prints everything that can be read, and ends with 1.
Usage: screen.py [words]
"""
import re
import sys
import xml.etree.ElementTree as ET


def main():
    screen = sys.stdin.read()
    try:
        root = ET.fromstring(screen[screen.index("<") :])
    except (ValueError, ET.ParseError):
        return 1
    for node in root.iter("node"):
        words = node.get("content-desc") or node.get("text") or ""
        if len(sys.argv) == 1:
            if words:
                print("  ", node.get("package"), repr(words))
        elif words.split("\n")[0] == sys.argv[1]:
            left, top, right, bottom = map(int, re.findall(r"\d+", node.get("bounds")))
            print((left + right) // 2, (top + bottom) // 2)
            return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
