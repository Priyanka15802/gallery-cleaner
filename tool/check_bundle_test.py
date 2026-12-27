#!/usr/bin/env python3
"""Tests check_bundle.py on made-up bundles: python3 tool/check_bundle_test.py"""
import contextlib
import io
import os
import tempfile
import unittest
import zipfile

import check_bundle

APP = ("app.example", "1.0.0", "7")


def varint(value):
    out = bytearray()
    while value > 0x7F:
        out.append(value & 0x7F | 0x80)
        value >>= 7
    return bytes([*out, value])


def field(number, value):
    if isinstance(value, int):
        return varint(number << 3) + varint(value)
    value = value.encode() if isinstance(value, str) else value
    return varint(number << 3 | 2) + varint(len(value)) + value


def element(name, attributes, *children):
    """An aapt.pb.XmlNode, as check_bundle.elements reads it."""
    body = field(3, name)
    for key, value in attributes.items():
        body += field(4, field(2, key) + field(3, value))
    return field(1, body + b"".join(field(5, child) for child in children))


def manifest(*permissions, tag="uses-permission"):
    package, version_name, version_code = APP
    return element(
        "manifest",
        {"package": package, "versionName": version_name, "versionCode": version_code},
        element("uses-sdk", {"targetSdkVersion": str(check_bundle.LOWEST_TARGET)}),
        *(element(tag, {"name": name}) for name in permissions),
        element("application", {}),
    )


def problems(behind="no", **manifests):
    """What the check says about a bundle with these manifests, by module."""
    with tempfile.TemporaryDirectory() as folder:
        path = os.path.join(folder, "made_up.aab")
        with zipfile.ZipFile(path, "w") as bundle:
            for module, content in manifests.items():
                bundle.writestr(f"{module}/manifest/AndroidManifest.xml", content)
            bundle.writestr("BundleConfig.pb", field(2, field(2, field(2, 2))))
            bundle.writestr(check_bundle.MAPPING, "")
        with contextlib.redirect_stdout(io.StringIO()):
            return check_bundle.problems(path, *APP, "none", behind)


class CheckBundleTest(unittest.TestCase):
    def test_a_good_bundle_passes(self):
        self.assertEqual(problems(base=manifest("android.permission.ACCESS_NETWORK_STATE")), [])

    def test_the_advertising_id_stops_it(self):
        # Spelled out, so that a typing mistake in check_bundle.py is found.
        for name in (
            "com.google.android.gms.permission.AD_ID",
            "android.permission.ACCESS_ADSERVICES_AD_ID",
        ):
            wanted = [f"The app asks for the advertising ID ({name}). The store form says that we do not use it."]
            with self.subTest(name):
                self.assertEqual(problems(base=manifest(name)), wanted)
                self.assertEqual(problems(base=manifest(name, tag="uses-permission-sdk-23")), wanted)
                self.assertEqual(problems(base=manifest(), extra=manifest(name)), wanted)

    def test_the_internet_stops_it(self):
        self.assertEqual(problems(base=manifest("android.permission.INTERNET")), ["The app asks for internet access."])


    def test_work_behind_other_apps_needs_its_switch(self):
        names = (
            "android.permission.FOREGROUND_SERVICE",
            "android.permission.FOREGROUND_SERVICE_DATA_SYNC",
            "android.permission.WAKE_LOCK",
        )
        self.assertEqual(problems("yes", base=manifest(*names)), [])
        for name in names:
            with self.subTest(name):
                self.assertEqual(
                    problems(base=manifest(name)), [f"The app asks for {name}, which does not belong here."]
                )
                left = [other for other in names if other != name]
                self.assertEqual(problems("yes", base=manifest(*left)), [f"The app does not ask for {name}."])
        other = "android.permission.FOREGROUND_SERVICE_LOCATION"
        self.assertEqual(len(problems("yes", base=manifest(*names, other))), 1)


if __name__ == "__main__":
    unittest.main()
