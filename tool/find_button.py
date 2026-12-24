#!/usr/bin/env python3
"""Finds the yes or no button of a question from Android itself.

Reads the screen from `uiautomator dump` on standard input and prints where to
tap. Ends with 1 when no such question is open.
"""
import re
import sys
import xml.etree.ElementTree as ET

# Only the photo permission and the questions of the image library.
PACKAGES = re.compile(r"permissioncontroller|providers\.media|mediaprovider")
YES = ("allow all", "allow", "delete", "move to trash", "move to bin", "restore", "yes")
NO = ("don’t allow", "don't allow", "deny", "cancel", "no")


def main():
    text = sys.stdin.read()
    wanted = YES if sys.argv[1] == "yes" else NO
    try:
        root = ET.fromstring(text[text.index("<") :])
    except (ValueError, ET.ParseError):
        return 1
    found = {}
    for node in root.iter("node"):
        if node.get("clickable") == "true" and PACKAGES.search(node.get("package", "")):
            found[node.get("text", "").strip().lower()] = node.get("bounds")
    for name in wanted:
        if name in found:
            left, top, right, bottom = map(int, re.findall(r"\d+", found[name]))
            print((left + right) // 2, (top + bottom) // 2)
            return 0
    if found:
        print("Unknown buttons:", list(found), file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
