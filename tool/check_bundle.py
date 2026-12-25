#!/usr/bin/env python3
"""Checks a Play bundle (.aab) before it goes to Google Play.

Usage: check_bundle.py <file.aab> <app id> <version name> <version code>
Fails if the bundle can use the internet, has another id or version, or lacks
the symbols that make crash reports in Play Console readable.
"""
import re
import sys
import zipfile

SYMBOLS = "BUNDLE-METADATA/com.android.tools.build.debugsymbols/"
MAPPING = "BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map"
INTERNET = "android.permission.INTERNET"


def _varint(data, at):
    value = shift = 0
    while True:
        byte = data[at]
        at += 1
        value |= (byte & 0x7F) << shift
        shift += 7
        if byte < 0x80:
            return value, at


def _fields(data):
    """Yields (number, value) for each field of a protobuf message."""
    at = 0
    while at < len(data):
        tag, at = _varint(data, at)
        kind = tag & 7
        if kind == 0:
            value, at = _varint(data, at)
        else:
            size = 8 if kind == 1 else 4 if kind == 5 else None
            if size is None:
                if kind != 2:
                    raise ValueError(f"unknown protobuf wire type {kind}")
                size, at = _varint(data, at)
            value, at = data[at : at + size], at + size
            if len(value) != size:
                raise ValueError("the manifest ends too early")
        yield tag >> 3, value


def elements(node):
    """Yields (tag name, attributes) for each element of a manifest.

    A bundle keeps its manifest as aapt.pb.XmlNode: field 1 is an element, whose
    name is 3, attributes 4 (name 2, value 3) and children 5.
    """
    for number, element in _fields(node):
        if number != 1:
            continue
        name, attributes, children = "", {}, []
        for field, value in _fields(element):
            if field == 3:
                name = value.decode()
            elif field == 4:
                parts = dict(_fields(value))
                attributes[parts.get(2, b"").decode()] = parts.get(3, b"").decode()
            elif field == 5:
                children.append(value)
        yield name, attributes
        for child in children:
            yield from elements(child)


def problems(path, app_id, version_name, version_code):
    found = []
    with zipfile.ZipFile(path) as bundle:
        names = bundle.namelist()
        manifests = [n for n in names if re.fullmatch(r"[^/]+/manifest/AndroidManifest\.xml", n)]
        if "base/manifest/AndroidManifest.xml" not in manifests:
            return ["This is not an app bundle: it has no base manifest."]
        for manifest in manifests:
            parts = list(elements(bundle.read(manifest)))
            permissions = sorted(a.get("name", "") for n, a in parts if n.startswith("uses-permission"))
            print(manifest, "asks for:", *(permissions or ["nothing"]), sep="\n  ")
            if INTERNET in permissions:
                found.append("The app asks for internet access.")
            if manifest.startswith("base/"):
                root = next((a for n, a in parts if n == "manifest"), {})
                application = next((a for n, a in parts if n == "application"), {})
                for key, wanted in (
                    ("package", app_id),
                    ("versionName", version_name),
                    ("versionCode", version_code),
                ):
                    if root.get(key) != wanted:
                        found.append(f"{key} is {root.get(key)}, not {wanted}.")
                if application.get("debuggable") == "true":
                    found.append("This is a debug build.")
        if MAPPING not in names:
            found.append("The Java and Kotlin symbol file (proguard.map) is missing.")
        for abi in sorted({n.split("/")[2] for n in names if n.startswith("base/lib/")}):
            for library in ("libflutter.so", "libapp.so"):
                if not any(n.startswith(f"{SYMBOLS}{abi}/{library}.") for n in names):
                    found.append(f"The symbols of {library} for {abi} are missing.")
    return found


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    found = problems(*sys.argv[1:])
    for problem in found:
        print(f"::error::{problem}")
    if found:
        sys.exit(1)
    print("Good: the bundle cannot use the internet, and its id, version and symbols are right.")


if __name__ == "__main__":
    main()
