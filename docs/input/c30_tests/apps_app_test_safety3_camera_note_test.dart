// Track C, task C30, finding 6 in docs/input/safety3.md. Fails on main of
// 27 December 2026 (638f528). Copy it to
// apps/app/test/safety3_camera_note_test.dart.
//
// "Where the space is" says under the camera's photos: "The app never touches
// these." Since B44 the app looks at a few camera photos after a clean and
// shows one of them on Done, as the policy says ("To choose it, the app looks
// at a few of your camera photos from that week"). What stays true is that it
// never ticks or moves them. The same sentence is in all seven languages
// (`spaceCameraNote`); docs/input/hindi.md and the other files have a line
// for each.

import 'dart:io';

import 'package:app/l10n/app_text.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the line under the camera does not say that the app never touches '
      'the photos that it shows after a clean', () async {
    final text = await AppText.delegate.load(const Locale('en'));
    final policy = File('assets/privacy/en.txt').readAsStringSync();
    expect(policy, contains('the app looks at a few of your camera photos'));
    expect(text.spaceCameraNote.toLowerCase(), isNot(contains('touch')));
  });
}
