// Track C, task C30, finding 6 in docs/input/safety3.md: since B44 the app
// looks at a few camera photos after a clean and shows one on Done. So the line
// under the camera on "Where the space is" may not say that it never touches
// them. It never ticks or moves them.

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
