import 'dart:math' as math;
import 'dart:typed_data';

/// What an image looks like, small enough to keep for every image on a phone.
///
/// The 64-bit difference [hash] finds candidates fast. It is too coarse to
/// tell two cards with the same background and different words apart, so
/// [colours] and [aspectRatio] have to agree as well.
final class ImageFingerprint {
  const ImageFingerprint({
    required this.hash,
    required this.colours,
    required this.aspectRatio,
  });

  /// Previews with a shorter side than this say too little about the image.
  static const int minPreviewSide = 32;

  /// Two hashes may differ in this many of their 64 bits.
  static const int maxHashDistance = 7;

  /// How far any one part of the image may differ, from 0 to 255.
  static const int maxColourDistance = 16;

  static const double _maxAspectDifference = 0.03;

  /// A plain image has no edges to compare, only noise.
  static const int _minBrightnessRange = 10;

  static const int _colourGrid = 24;

  /// Bills, reports, ID cards and screenshots are mostly one plain colour.
  /// Two different ones look the same when small, because only a name or an
  /// amount differs. Above this share of plain cells we do not compare.
  static const double _maxPlainShare = 0.7;
  static const int _plainDistance = 24;

  /// One bit for each pair of neighbours in a 9 by 8 grid of brightness: set
  /// when the left one is brighter.
  final int hash;

  /// Average red, green and blue of each cell in a 24 by 24 grid.
  final Uint8List colours;

  /// Width divided by height, of the preview as a person sees it.
  final double aspectRatio;

  /// Reads a preview of opaque RGBA pixels, already turned the right way up.
  /// Use the same preview size for every image.
  ///
  /// Null when the preview is too small or too plain to compare safely. Such an
  /// image can still have exact copies.
  static ImageFingerprint? fromRgba(
    Uint8List rgba, {
    required int width,
    required int height,
  }) {
    if (rgba.length != width * height * 4) {
      throw ArgumentError.value(
        rgba.length,
        'rgba.length',
        'A $width by $height preview needs ${width * height * 4} bytes',
      );
    }
    if (math.min(width, height) < minPreviewSide) return null;

    final brightness = <double>[
      for (final (r, g, b) in _averages(rgba, width, height, 9, 8))
        0.299 * r + 0.587 * g + 0.114 * b,
    ];
    final range = brightness.reduce(math.max) - brightness.reduce(math.min);
    if (range < _minBrightnessRange) return null;

    var hash = 0;
    for (var row = 0; row < 8; row++) {
      for (var column = 0; column < 8; column++) {
        final left = brightness[row * 9 + column];
        final right = brightness[row * 9 + column + 1];
        // Half a level apart is rounding, not an edge.
        hash = (hash << 1) | (left > right + 0.5 ? 1 : 0);
      }
    }

    final colours = Uint8List(_colourGrid * _colourGrid * 3);
    var at = 0;
    for (final (r, g, b) in _averages(
      rgba,
      width,
      height,
      _colourGrid,
      _colourGrid,
    )) {
      colours[at++] = r.round();
      colours[at++] = g.round();
      colours[at++] = b.round();
    }

    if (_plainShare(colours) > _maxPlainShare) return null;

    return ImageFingerprint(
      hash: hash,
      colours: colours,
      aspectRatio: width / height,
    );
  }

  /// True when both are the same picture, allowing for a resize or another
  /// round of compression.
  bool looksLike(ImageFingerprint other) {
    if (hashDistance(hash, other.hash) > maxHashDistance) return false;
    final aspectDifference = (aspectRatio - other.aspectRatio).abs();
    if (aspectDifference >
        _maxAspectDifference * math.min(aspectRatio, other.aspectRatio)) {
      return false;
    }
    for (var i = 0; i < colours.length; i++) {
      if ((colours[i] - other.colours[i]).abs() > maxColourDistance) {
        return false;
      }
    }
    return true;
  }

  /// How many of the 64 bits differ.
  static int hashDistance(int a, int b) {
    var x = a ^ b;
    x -= (x >>> 1) & 0x5555555555555555;
    x = (x & 0x3333333333333333) + ((x >>> 2) & 0x3333333333333333);
    x = (x + (x >>> 4)) & 0x0f0f0f0f0f0f0f0f;
    return (x * 0x0101010101010101) >>> 56;
  }

  /// The share of cells that are close to the most typical colour.
  static double _plainShare(Uint8List colours) {
    final cells = colours.length ~/ 3;
    int typical(int channel) {
      final values = <int>[
        for (var i = channel; i < colours.length; i += 3) colours[i],
      ]..sort();
      return values[cells ~/ 2];
    }

    final (r, g, b) = (typical(0), typical(1), typical(2));
    var plain = 0;
    for (var i = 0; i < colours.length; i += 3) {
      if ((colours[i] - r).abs() <= _plainDistance &&
          (colours[i + 1] - g).abs() <= _plainDistance &&
          (colours[i + 2] - b).abs() <= _plainDistance) {
        plain++;
      }
    }
    return plain / cells;
  }

  /// Average colour of each cell, row by row. Pixels on the line between two
  /// cells count for both by their share, so that a preview one pixel wider
  /// gives nearly the same answer.
  static List<(double, double, double)> _averages(
    Uint8List rgba,
    int width,
    int height,
    int columns,
    int rows,
  ) {
    final cellWidth = width / columns;
    final cellHeight = height / rows;
    final area = cellWidth * cellHeight;
    final cells = <(double, double, double)>[];
    for (var row = 0; row < rows; row++) {
      final top = row * cellHeight;
      final bottom = top + cellHeight;
      final lastY = math.min(bottom.ceil(), height);
      for (var column = 0; column < columns; column++) {
        final left = column * cellWidth;
        final right = left + cellWidth;
        final lastX = math.min(right.ceil(), width);
        var r = 0.0, g = 0.0, b = 0.0;
        for (var y = top.floor(); y < lastY; y++) {
          final shareY = math.min(bottom, y + 1) - math.max(top, y);
          var pixel = (y * width + left.floor()) * 4;
          for (var x = left.floor(); x < lastX; x++) {
            final share = shareY * (math.min(right, x + 1) - math.max(left, x));
            r += rgba[pixel] * share;
            g += rgba[pixel + 1] * share;
            b += rgba[pixel + 2] * share;
            pixel += 4;
          }
        }
        cells.add((r / area, g / area, b / area));
      }
    }
    return cells;
  }
}
