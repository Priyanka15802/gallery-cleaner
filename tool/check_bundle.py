#!/usr/bin/env python3
"""Checks a Play bundle (.aab) before it goes to Google Play.

Usage: check_bundle.py <file.aab> <app id> <version name> <version code> <gallery> <behind>
<gallery> says which photo permissions belong in it: none for the pretend
gallery, images, or videos for images and videos.
<behind> says whether a search goes on behind other apps: yes or no.
Fails if the bundle can use the internet, asks for the advertising ID, has
another id or version, asks for other photo permissions or for work behind other apps
that does not belong in it, is made for an older
Android than Google Play accepts, does not fit phones with 16 KB memory pages,
or lacks the symbols that make crash reports in Play Console readable.
"""
import re
import struct
import sys
import zipfile

SYMBOLS = "BUNDLE-METADATA/com.android.tools.build.debugsymbols/"
MAPPING = "BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map"
INTERNET = "android.permission.INTERNET"

# The store form says that we do not use the advertising ID, but a library could
# ask for it. The first name is Google Play services', the second Android's own.
ADVERTISING_ID = (
    "com.google.android.gms.permission.AD_ID",
    "android.permission.ACCESS_ADSERVICES_AD_ID",
)

# developer.android.com/google/play/requirements/target-sdk: 36 since 31 August 2026.
LOWEST_TARGET = 36

# Each photo permission with its last Android version. None means no end.
IMAGES = {
    "android.permission.READ_MEDIA_IMAGES": None,
    "android.permission.READ_MEDIA_VISUAL_USER_SELECTED": None,
    "android.permission.READ_EXTERNAL_STORAGE": "32",
}
GALLERIES = {
    "none": {},
    "images": IMAGES,
    "videos": {**IMAGES, "android.permission.READ_MEDIA_VIDEO": None},
}
ABOUT_PHOTOS = re.compile(r".*\.(READ_MEDIA_\w+|\w+_EXTERNAL_STORAGE|ACCESS_MEDIA_LOCATION|MANAGE_MEDIA)")

# packages/engine/android/src/behind/AndroidManifest.xml. Google Play wants these declared.
BEHIND = {
    "android.permission.FOREGROUND_SERVICE": None,
    "android.permission.FOREGROUND_SERVICE_DATA_SYNC": None,
    "android.permission.WAKE_LOCK": None,
}
BEHINDS = {"yes": BEHIND, "no": {}}
ABOUT_BEHIND = re.compile(r"android\.permission\.(FOREGROUND_SERVICE\w*|WAKE_LOCK)")

# developer.android.com/guide/practices/page-sizes: only 64-bit phones have such pages.
PAGE = 16 * 1024
WIDE = ("arm64-v8a", "x86_64")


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


def misfit(library):
    """Says why a 64-bit library does not fit 16 KB pages, or gives None."""
    if library[:6] != b"\x7fELF\x02\x01":
        return "it is not a 64-bit library"
    (table,) = struct.unpack_from("<Q", library, 32)
    size, count = struct.unpack_from("<HH", library, 54)
    loads, protected = [], []
    for index in range(count):
        kind, _, _, start, _, _, length, align = struct.unpack_from("<IIQQQQQQ", library, table + index * size)
        if kind == 1:  # PT_LOAD
            loads.append(start + length)
            if align < PAGE:
                return f"it is laid out for pages of {align} bytes"
        elif kind == 0x6474E552:  # PT_GNU_RELRO
            protected.append(start + length)
    if not loads:
        return "it has nothing to load"
    if any(end % PAGE and end not in loads for end in protected):
        return "its read-only part ends inside a page"
    return None


def page_problems(archive):
    found = []
    for name in archive.namelist():
        parts = name.split("/")
        if name.endswith(".so") and "lib" in parts and parts[-2] in WIDE:
            why = misfit(archive.read(name))
            if why:
                found.append(f"{name} does not fit 16 KB memory pages: {why}.")
    return found


def permission_problems(asked, wanted, about):
    """asked has (name, last Android version or None) for each permission."""
    found = []
    these = {(name, last) for name, last in asked if about.fullmatch(name)}
    for name, last in sorted(these - set(wanted.items()), key=str):
        found.append(f"The app asks for {name}{f' up to API {last}' if last else ''}, which does not belong here.")
    for name, last in sorted(set(wanted.items()) - these, key=str):
        found.append(f"The app does not ask for {name}{f' up to API {last}' if last else ''}.")
    return found


def zip_alignment(config):
    """BundleConfig.optimizations.uncompress_native_libraries.alignment: 2 is 16 KB."""
    libraries = dict(_fields(dict(_fields(config)).get(2, b""))).get(2, b"")
    return dict(_fields(libraries)).get(2, 0)


def problems(path, app_id, version_name, version_code, gallery, behind):
    found = []
    asked = set()
    with zipfile.ZipFile(path) as bundle:
        names = bundle.namelist()
        manifests = [n for n in names if re.fullmatch(r"[^/]+/manifest/AndroidManifest\.xml", n)]
        if "base/manifest/AndroidManifest.xml" not in manifests:
            return ["This is not an app bundle: it has no base manifest."]
        for manifest in manifests:
            parts = list(elements(bundle.read(manifest)))
            here = [a for n, a in parts if n.startswith("uses-permission")]
            permissions = sorted(a.get("name", "") for a in here)
            asked |= {(a.get("name", ""), a.get("maxSdkVersion")) for a in here}
            print(manifest, "asks for:", *(permissions or ["nothing"]), sep="\n  ")
            if INTERNET in permissions:
                found.append("The app asks for internet access.")
            for name in ADVERTISING_ID:
                if name in permissions:
                    found.append(f"The app asks for the advertising ID ({name}). The store form says that we do not use it.")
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
                target = next((a.get("targetSdkVersion", "") for n, a in parts if n == "uses-sdk"), "")
                if not target.isdigit() or int(target) < LOWEST_TARGET:
                    found.append(f"The target is API {target or 'unknown'}. Google Play asks for {LOWEST_TARGET} or later.")
                if application.get("debuggable") == "true":
                    found.append("This is a debug build.")
        found += permission_problems(asked, GALLERIES[gallery], ABOUT_PHOTOS)
        found += permission_problems(asked, BEHINDS[behind], ABOUT_BEHIND)
        found += page_problems(bundle)
        if zip_alignment(bundle.read("BundleConfig.pb")) < 2:
            found.append("Google would pack the libraries for 4 KB memory pages, not 16 KB.")
        if MAPPING not in names:
            found.append("The Java and Kotlin symbol file (proguard.map) is missing.")
        for abi in sorted({n.split("/")[2] for n in names if n.startswith("base/lib/")}):
            for library in ("libflutter.so", "libapp.so"):
                if not any(n.startswith(f"{SYMBOLS}{abi}/{library}.") for n in names):
                    found.append(f"The symbols of {library} for {abi} are missing.")
    return found


def main():
    if len(sys.argv) != 7 or sys.argv[5] not in GALLERIES or sys.argv[6] not in BEHINDS:
        sys.exit(__doc__)
    found = problems(*sys.argv[1:])
    for problem in found:
        print(f"::error::{problem}")
    if found:
        sys.exit(1)
    print("Good: the bundle cannot use the internet or the advertising ID, and its id, version,")
    print("target, permissions, memory pages and symbols are right.")


if __name__ == "__main__":
    main()
