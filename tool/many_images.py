#!/usr/bin/env python3
"""Packs many small images, all different, into one file.
Usage: many_images.py <out.tar> <count>
"""
import io, random, struct, sys, tarfile, zlib


def chunk(kind, data):
    body = kind + data
    return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body))


draw = random.Random(7)
with tarfile.open(sys.argv[1], "w") as tar:
    for i in range(int(sys.argv[2])):
        # One in ten is large enough for the models and for the search for
        # near-copies. The rest are quick, and all have their own bytes.
        side = 40 if i % 10 == 0 else 31
        rows = b"".join(b"\0" + draw.randbytes(side * 3) for _ in range(side))
        png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", side, side, 8, 2, 0, 0, 0))
               + chunk(b"IDAT", zlib.compress(rows, 0)) + chunk(b"IEND", b""))
        file = tarfile.TarInfo(f"IMG-20261201-WA{i:05}.png")
        # The numbers are those that Android gives its photos.
        file.size, file.mode, file.uid, file.gid = len(png), 0o664, 1023, 1023
        tar.addfile(file, io.BytesIO(png))
