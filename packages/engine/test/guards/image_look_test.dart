import 'dart:math';
import 'dart:typed_data';

import 'package:engine/src/guards/image_look.dart';
import 'package:flutter_test/flutter_test.dart';

/// A preview painted pixel by pixel.
ImageLook _look(int Function(int x, int y) grey, {int w = 192, int h = 256}) {
  final rgba = Uint8List(w * h * 4);
  for (var i = 0; i < w * h; i++) {
    rgba.fillRange(i * 4, i * 4 + 3, grey(i % w, i ~/ w));
    rgba[i * 4 + 3] = 255;
  }
  return ImageLook.fromRgba(rgba, width: w, height: h);
}

/// Letters: ink at every other pixel, in [lines] rows of [height] pixels.
int Function(int, int) _print({
  required int lines,
  required int height,
  int paper = 246,
  int ink = 40,
}) => (x, y) {
  final line = y ~/ (height * 2);
  final isInk = line < lines && y % (height * 2) >= height && x.isEven;
  return isInk && x > 20 && x < 150 ? ink : paper;
};

void main() {
  test('small print on light paper is a page', () {
    expect(_look(_print(lines: 6, height: 4)).isPage, isTrue);
  });

  test('a few large words are not', () {
    expect(_look(_print(lines: 3, height: 24)).isPage, isFalse);
    expect(_look(_print(lines: 2, height: 4)).isPage, isFalse);
  });

  test('print on a dark card is not', () {
    final dark = _print(lines: 6, height: 4, paper: 30, ink: 240);
    expect(_look(dark).isPage, isFalse);
  });

  test('grain is not smooth, a gradient is', () {
    final random = Random(1);
    final photo = _look((x, y) => 100 + random.nextInt(40));
    expect(photo.isSmooth, isFalse);
    expect(photo.isPage, isFalse);
    final card = _look((x, y) => 60 + y ~/ 2);
    expect(card.isSmooth, isTrue);
    expect(card.isPage, isFalse);
  });

  test('a tiny image says nothing, so it counts as a photo', () {
    expect(_look((x, y) => 200, w: 40, h: 40).isSmooth, isFalse);
  });

  test('the size has to match the pixels', () {
    expect(
      () => ImageLook.fromRgba(Uint8List(8), width: 2, height: 2),
      throwsArgumentError,
    );
  });
}
