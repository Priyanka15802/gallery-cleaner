import 'dart:math' as math;
import 'dart:typed_data';

import 'package:engine/src/videos/photo_inside.dart';
import 'package:flutter_test/flutter_test.dart';

const int _width = 145;
const int _height = 256;

void main() {
  bool look(int Function(int x, int y) brightness) {
    final rgba = Uint8List(_width * _height * 4);
    for (var y = 0; y < _height; y++) {
      for (var x = 0; x < _width; x++) {
        final at = (y * _width + x) * 4;
        rgba.fillRange(at, at + 3, brightness(x, y));
        rgba[at + 3] = 255;
      }
    }
    return hasPhotoInside(rgba, width: _width, height: _height);
  }

  bool inDisc(int x, int y, int across) =>
      math.pow(x - 70, 2) + math.pow(y - 120, 2) <= math.pow(across / 2, 2);

  test('finds a round photo, a fifth as wide as the picture', () {
    final random = math.Random(1);
    expect(
      look((x, y) => inDisc(x, y, 29) ? random.nextInt(200) : 210),
      isTrue,
    );
  });

  test('a flat card and a gradient have none', () {
    expect(look((x, y) => 210), isFalse);
    expect(look((x, y) => y * 200 ~/ _height), isFalse);
  });

  test('lines of small writing are no photo', () {
    final random = math.Random(1);
    // Eight rows of letters, then five of the card's colour.
    expect(look((x, y) => y % 13 < 8 ? random.nextInt(200) : 210), isFalse);
  });

  test('a picture smaller than the photo looked for has none', () {
    expect(
      hasPhotoInside(Uint8List(20 * 20 * 4), width: 20, height: 20),
      isFalse,
    );
  });
}
