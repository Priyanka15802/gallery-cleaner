// From Track C (C21, finding 3 in docs/input/safety2.md).
//
// The engine keeps a picture of 24 by 24 coloured squares, and a 64-bit hash,
// of every image it has opened, in the table `prints`
// (packages/engine/lib/src/scan/scan_store.dart, `_saveReadings`, and
// `ImageFingerprint.colours`), so that it can find copies that were resized.
// It is kept as long as the image is in the gallery or in the bin. The policy
// once named such a copy only for the images that the person asked it to keep
// (`kept_looks`). So the sentence has to say it of every image.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the policy does not say that only kept images leave a small copy of '
      'how they look', () {
    final policy = File('assets/privacy/en.txt').readAsStringSync();
    expect(policy, contains('very small copy of how'));
    expect(
      policy,
      isNot(
        contains(
          'which images you asked it to keep and a very small copy of how '
          'they look',
        ),
      ),
      reason:
          'the notes hold such a copy of every image that was opened, also '
          'of photos with a face, not only of the images the person kept',
    );
  });
}
