import 'dart:typed_data';

import 'package:engine/src/text/reading_parts.dart';
import 'package:flutter_test/flutter_test.dart';

const int _side = 100;

/// White, with ink on these rows.
Uint8List _image(Iterable<(int, int)> bands, {bool framed = false}) {
  final rgba = Uint8List(_side * _side * 4)
    ..fillRange(0, _side * _side * 4, 255);
  void ink(int x, int y) =>
      rgba.fillRange((y * _side + x) * 4, (y * _side + x) * 4 + 3, 0);
  for (final (from, to) in bands) {
    for (var y = from; y < to; y++) {
      for (var x = 20; x < 60; x++) {
        ink(x, y);
      }
    }
  }
  if (framed) {
    for (var y = 0; y < _side; y++) {
      ink(8, y);
    }
  }
  return rgba;
}

double? _cut(Uint8List image) => placeToCut(image, width: _side, height: _side);

void main() {
  final page = [for (var y = 10; y < 90; y += 10) (y, y + 4)];

  test('cuts between two lines, below the first few', () {
    final cut = _cut(_image(page))!;
    expect(cut, inInclusiveRange(0.2, 0.4));
    final row = (cut * _side).floor();
    expect(page.any((line) => row >= line.$1 && row < line.$2), isFalse);
  });

  test('not when there are few lines, as on a card', () {
    expect(_cut(_image(page.take(4))), isNull);
  });

  test('not when no row is clear', () {
    expect(_cut(_image(page, framed: true)), isNull);
  });

  test('not when little would be left to save', () {
    expect(
      _cut(_image([(5, 65), (70, 72), (76, 78), (82, 84), (88, 90)])),
      isNull,
    );
  });

  test('not on an empty image', () => expect(_cut(_image([])), isNull));
}
