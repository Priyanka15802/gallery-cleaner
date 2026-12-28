#!/usr/bin/env python3
"""Tests tap_notes.py on made-up notes: python3 tool/blind_taps_test.py"""
import json
import pathlib
import unittest

import tap_notes

APP = "app.example.gallery"
ROOT = pathlib.Path(__file__).resolve().parent.parent


def touch(at, action, x=10, y=20):
    return (at, f":Sending Touch (ACTION_{action}): 0:({x:.1f},{y:.1f})")


def log(at, level, tag, words, pid=77):
    return f"        {at:.3f}  {pid}  {pid} {level} {tag}: {words}"


class Taps(unittest.TestCase):
    def test_a_drag_is_no_tap(self):
        notes = [touch(1, "DOWN"), touch(1, "UP"), touch(2, "DOWN"), touch(2, "MOVE"), touch(2, "UP")]
        self.assertEqual([tap.at for tap in tap_notes.taps(notes)], [1])

    def test_after_the_home_key_taps_do_not_count(self):
        notes = [
            (1, ":Sending Key (ACTION_DOWN): 3    // KEYCODE_HOME"),
            touch(2, "DOWN"), touch(2, "UP"),
            (3, ":Switch: #Intent;component=app.example/.Main;end"),
            touch(4, "DOWN"), touch(4, "UP"),
        ]
        self.assertEqual([tap.in_app for tap in tap_notes.taps(notes)], [False, True])

    def test_a_monkey_that_is_silent_about_fingers(self):
        pause = "Sleeping for 150 milliseconds"
        notes = [
            (1, ":Switch: #Intent;component=app.example/.Main;end"), (1, pause),
            (2, pause),
            (3, ":Sending Key (ACTION_DOWN): 3    // KEYCODE_HOME"),
            (3, ":Sending Key (ACTION_UP): 3    // KEYCODE_HOME"), (3, pause),
            (4, pause),
        ]
        self.assertEqual(
            tap_notes.taps(notes),
            [tap_notes.Tap(2, None, None, True), tap_notes.Tap(4, None, None, False)],
        )


class Faults(unittest.TestCase):
    def test_a_crash_of_the_app(self):
        lines = [
            log(5, "E", "AndroidRuntime", "FATAL EXCEPTION: main"),
            log(5, "E", "AndroidRuntime", f"Process: {APP}, PID: 77"),
            log(5, "E", "AndroidRuntime", "java.lang.IllegalStateException: no"),
            log(5, "E", "AndroidRuntime", "\tat somewhere"),
        ]
        self.assertEqual(
            tap_notes.log_faults(lines, APP),
            [(5.0, "The app crashed: java.lang.IllegalStateException: no")],
        )

    def test_a_crash_of_another_app(self):
        lines = [
            log(5, "E", "AndroidRuntime", "FATAL EXCEPTION: main"),
            log(5, "E", "AndroidRuntime", "Process: com.other, PID: 77"),
        ]
        self.assertEqual(tap_notes.log_faults(lines, APP), [])

    def test_the_other_kinds(self):
        lines = [
            log(1, "F", "libc", "Fatal signal 11 (SIGSEGV), code 1 in tid 9 (1.ui), pid 77 (example.gallery)"),
            log(2, "E", "ActivityManager", f"ANR in {APP} ({APP}/.MainActivity)"),
            log(3, "E", "flutter", "[ERROR:flutter/runtime/dart_vm_initializer.cc(40)] Unhandled Exception: x"),
            log(4, "I", "flutter", "Another exception was thrown: x"),
        ]
        self.assertEqual([f.at for f in tap_notes.log_faults(lines, APP)], [1, 2, 3, 4])

    def test_the_place_of_an_error_belongs_to_it(self):
        lines = [
            log(3, "E", "flutter", "[ERROR:flutter/x.cc(40)] Unhandled Exception: x"),
            log(3, "E", "flutter", "#0      State.context (package:flutter/framework.dart:961)"),
            log(3, "E", "flutter", "<asynchronous suspension>"),
        ]
        self.assertEqual(len(tap_notes.log_faults(lines, APP)), 1)

    def test_what_flutter_says_at_every_start(self):
        line = log(1, "I", "flutter", "[IMPORTANT:flutter/shell/x.cc(1)] Using the Impeller backend.")
        leaving = log(1, "E", "flutter", "[ERROR:flutter/egl.cc(56)] EGL Error: Success (12288) in x.cc:161")
        self.assertEqual(tap_notes.log_faults([line, leaving], APP), [])

    def test_what_the_monkey_noticed(self):
        notes = [(1, f"// NOT RESPONDING: {APP} (pid 7)"), (2, "// CRASH: com.other (pid 8)")]
        self.assertEqual([f.at for f in tap_notes.monkeys_faults(notes, APP)], [1])


class Images(unittest.TestCase):
    one, two, photo = "Pictures/one.jpg", "Pictures/two.jpg", "DCIM/Camera/me.jpg"

    def wrong(self, before, now, deletions=0):
        before, now = tap_notes.on_phone(before), tap_notes.on_phone(now)
        return tap_notes.lost_images(before.plain | before.trashed, before, now, deletions)

    def test_the_bin_and_deleting(self):
        binned = "Pictures/.trashed-1800000000-one.jpg"
        self.assertEqual(self.wrong([self.one, self.two], [binned, self.two]), [])
        self.assertEqual(self.wrong([binned, self.two], [self.two], 1), [])

    def test_the_bin_of_android_17(self):
        for path in (".trash-storage/Pictures/.trashed-1800000000-one.jpg", ".trash-storage/.trashed-1800000000-a.jpg"):
            name = "Pictures/one.jpg" if "one" in path else "a.jpg"
            self.assertEqual(tap_notes.on_phone([path]), (set(), {name}))

    def test_gone_without_a_question(self):
        self.assertIn("never asked", self.wrong([self.one, self.two], [self.two])[0])

    def test_a_photo_from_the_camera(self):
        wrong = self.wrong([self.photo], ["DCIM/Camera/.trashed-1800000000-me.jpg"])
        self.assertIn("from the camera", wrong[0])
        self.assertIn("from the camera", self.wrong([self.photo], [], 1)[0])

    def test_a_name_that_was_not_there(self):
        self.assertIn("no image had", self.wrong([self.one], [self.one, self.two])[0])


class Words(unittest.TestCase):
    def test_the_number_in_every_language(self):
        for language in ("en", "hi", "mr"):
            words = json.loads((ROOT / f"apps/app/lib/l10n/app_{language}.arb").read_text("utf-8"))
            many = words["binHolds"].split("other{")[1][:-2]
            line = many.replace("{number}", "1,234").replace("{size}", "5.6 MB")
            self.assertEqual(tap_notes.count_in(words["binHolds"], line), 1234, language)
            one = words["binHolds"].split("=1{")[1].split("} other{")[0].replace("{size}", "5 MB")
            self.assertEqual(tap_notes.count_in(words["binHolds"], one), 1, language)
            self.assertIsNone(tap_notes.count_in(words["binHolds"], words["binTitle"]))


if __name__ == "__main__":
    unittest.main()
