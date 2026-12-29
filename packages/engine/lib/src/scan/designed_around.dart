import 'dart:typed_data';

/// C48: whether something was designed around the people on an image.
///
/// Many real forwards show somebody: a shopkeeper or a neighbour who wishes a
/// happy Diwali, a god as a painting or a statue. On the owner's own gallery,
/// nine of 24 forwards from the week of Diwali stood on Kept safe because a
/// person is on them (`docs/BENCH.md`). Such a poster has a smooth band of
/// colour, a frame or a ribbon of words along one edge at least. A photo that
/// somebody took has grain and texture to its edges, even with a greeting
/// written across it.
///
/// It decides nothing. It only says that the words are worth reading: what
/// they say decides, and an image with a face is never ticked.
abstract final class DesignedAround {
  /// The share of equally bright neighbours in the smoothest of the four edge
  /// bands, each a quarter of the image. On the drawn posters of
  /// `testdata/people_posters` it was at least this on 117 of 142, and on 5 of
  /// the 31 photos with words written across or below them (measured on a
  /// computer, in previews as large as the phone's).
  static const double smoothEdge = 0.6;

  static bool looksSo(Uint8List rgba, {required int width, required int height}) {
    if (width < _smallestSide ||
        height < _smallestSide ||
        rgba.length != width * height * 4) {
      return false;
    }
    final brightness = Uint8List(width * height);
    for (var i = 0; i < brightness.length; i++) {
      brightness[i] =
          (299 * rgba[i * 4] + 587 * rgba[i * 4 + 1] + 114 * rgba[i * 4 + 2]) ~/
          1000;
    }
    final band = height ~/ 4, side = width ~/ 4;
    final shares = <double>[
      _flatShare(brightness, width, 0, 0, width, band),
      _flatShare(brightness, width, 0, height - band, width, height),
      _flatShare(brightness, width, 0, 0, side, height),
      _flatShare(brightness, width, width - side, 0, width, height),
    ];
    return shares.any((share) => share >= smoothEdge);
  }

  static const int _smallestSide = 64;

  /// As `ImageLook`'s flat share, in one part of the preview.
  static double _flatShare(
    Uint8List brightness,
    int width,
    int left,
    int top,
    int right,
    int bottom,
  ) {
    var across = 0, down = 0;
    for (var y = top; y < bottom; y++) {
      for (var x = left; x < right; x++) {
        final at = y * width + x;
        if (x + 1 < right && (brightness[at] - brightness[at + 1]).abs() <= 1) {
          across++;
        }
        if (y + 1 < bottom &&
            (brightness[at] - brightness[at + width]).abs() <= 1) {
          down++;
        }
      }
    }
    final w = right - left, h = bottom - top;
    if (w < 2 || h < 2) return 0;
    return (across / ((w - 1) * h) + down / (w * (h - 1))) / 2;
  }
}
