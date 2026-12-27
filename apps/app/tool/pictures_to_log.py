#!/usr/bin/env python3
"""Prints the pictures of a walk, for helpers that cannot open the files of a run.

Each one is a line with its name and a JPEG in base64. Needs Pillow.
Usage: pictures_to_log.py <folder>
"""
import base64
import io
import pathlib
import sys

from PIL import Image

WIDTH = 480

for file in sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
    try:
        with Image.open(file) as opened:
            picture = opened.convert("RGB")
    except OSError:
        print("PICTURE", file.stem, "cannot be opened")
        continue
    if picture.width > WIDTH:
        height = round(picture.height * WIDTH / picture.width)
        picture = picture.resize((WIDTH, height), Image.Resampling.LANCZOS)
    jpeg = io.BytesIO()
    picture.save(jpeg, "JPEG", quality=70)
    print("PICTURE", file.stem, base64.b64encode(jpeg.getvalue()).decode())
