#!/usr/bin/env python3
"""Lays out the drawn cards for the phones.

Usage: phone_files.py <gallery> <out>
Writes <out>/other/<id>.<ext> for engine_lab's reading on Android, an empty
<out>/gallery beside it, and for the iPhone <out>/photos/IMG_<n>.<ext> with
<out>/iphone/labels.json, which engine_lab's part "prepare" reads.
"""
import csv
import hashlib
import json
import os
import pathlib
import shutil
import sys

HERE = pathlib.Path(__file__).resolve().parent


def main():
    gallery, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
    with open(os.environ.get("CARDS_CSV") or HERE / "cards.csv", encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    for name in ("other", "gallery", "photos", "iphone"):
        (out / name).mkdir(parents=True, exist_ok=True)
    labels = []
    for i, row in enumerate(rows):
        source = gallery / row["folder"] / row["file_name"]
        data = source.read_bytes()
        shutil.copyfile(source, out / "other" / f"{row['id']}{source.suffix}")
        # Plain names, because an iPhone gives forwards no telling name.
        shutil.copyfile(source, out / "photos" / f"IMG_{i:04}{source.suffix}")
        labels.append({
            "path": row["id"], "sha256": hashlib.sha256(data).hexdigest(), "date": row["date"],
            "source": "whatsapp" if "WhatsApp" in row["folder"] else "other",
        })
    (out / "iphone" / "labels.json").write_text(json.dumps(labels))
    print(f"{len(rows)} files laid out in {out}")


if __name__ == "__main__":
    main()
