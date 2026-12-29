#!/usr/bin/env python3
"""C43: lays out the drawn cards for the phones, each prepared in one cheap way.

Usage: prepare_ways.py <gallery> <out> <way>
Writes the same layout as phone_files.py (<out>/other, <out>/gallery,
<out>/photos and <out>/iphone/labels.json), but every image is first prepared
in <way>, so that the readers on the phones see what a second reading would
give them. The ways:

  as_is      unchanged, the first reading as the app does it today
  large      twice as wide and high, smoothly (the phones then read it larger)
  grey       grey, with its darkest and lightest hundredth stretched to black and white
  brightest  at each spot only the brightest of red, green and blue, stretched the same way
  inverted   light turned into dark and dark into light
  local_bw   black and white, each spot compared with the light around it
  latin      unchanged; on Android the reader for Latin letters reads it

The grey ways are saved as PNG, which keeps every pixel, and the coloured ones
as JPEG of quality 95. The unchanged ones keep their own file.
"""
import csv
import hashlib
import io
import json
import os
import pathlib
import sys

from PIL import Image, ImageChops, ImageFilter, ImageOps

HERE = pathlib.Path(__file__).resolve().parent
WAYS = ("as_is", "large", "grey", "brightest", "inverted", "local_bw", "latin")


def stretched(grey):
    return ImageOps.autocontrast(grey, cutoff=1)


def local_bw(grey):
    # A window of about a twentieth of the shorter side, as wide as a big letter.
    radius = max(8, min(grey.size) // 40)
    around = grey.filter(ImageFilter.BoxBlur(radius))
    # How much darker each spot is than the light around it.
    darker = ImageChops.subtract(around, grey)
    return darker.point(lambda v: 0 if v > 10 else 255)


def prepared(image, way):
    """The image as the reader should see it, and the file type to save it in."""
    if way in ("as_is", "latin"):
        return None, None
    rgb = ImageOps.exif_transpose(image).convert("RGB")
    if way == "large":
        return rgb.resize((rgb.width * 2, rgb.height * 2), Image.Resampling.LANCZOS), "JPEG"
    if way == "inverted":
        return ImageOps.invert(rgb), "JPEG"
    if way == "brightest":
        r, g, b = rgb.split()
        return stretched(ImageChops.lighter(ImageChops.lighter(r, g), b)), "PNG"
    grey = rgb.convert("L")
    if way == "grey":
        return stretched(grey), "PNG"
    if way == "local_bw":
        return local_bw(grey), "PNG"
    raise SystemExit(f"Unknown way: {way}")


def main():
    gallery, out, way = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]), sys.argv[3]
    if way not in WAYS:
        raise SystemExit(f"Unknown way: {way}. Known: {', '.join(WAYS)}")
    with open(os.environ.get("CARDS_CSV") or HERE / "cards.csv", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    for name in ("other", "gallery", "photos", "iphone"):
        (out / name).mkdir(parents=True, exist_ok=True)
    labels = []
    for i, row in enumerate(rows):
        source = gallery / row["folder"] / row["file_name"]
        data, suffix = source.read_bytes(), source.suffix
        with Image.open(io.BytesIO(data)) as image:
            picture, kind = prepared(image, way)
        if picture is not None:
            buffer = io.BytesIO()
            picture.save(buffer, kind, **({"quality": 95} if kind == "JPEG" else {}))
            data, suffix = buffer.getvalue(), ".jpg" if kind == "JPEG" else ".png"
        (out / "other" / f"{row['id']}{suffix}").write_bytes(data)
        # Plain names, because an iPhone gives forwards no telling name.
        (out / "photos" / f"IMG_{i:04}{suffix}").write_bytes(data)
        labels.append({
            "path": row["id"], "sha256": hashlib.sha256(data).hexdigest(), "date": row["date"],
            "source": "whatsapp" if "WhatsApp" in row["folder"] else "other",
        })
    (out / "iphone" / "labels.json").write_text(json.dumps(labels))
    print(f"{len(rows)} files prepared as {way} in {out}")


if __name__ == "__main__":
    main()
