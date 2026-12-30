import 'dart:math' as math;
import 'dart:typed_data';

/// How sharp and how light one of the person's own photos is.
final class PhotoQuality {
  const PhotoQuality({
    required this.sharpness,
    required this.isBlurred,
    required this.isDark,
  });

  /// The longer side of the preview. The limits below were measured at this
  /// size, so use it for every photo.
  static const int previewSide = 512;

  /// To compare shots of the same moment, higher is sharper. Zero when there is
  /// nothing on it to go by.
  final double sharpness;

  /// Not one edge is sharp, wherever one looks. A photo with a sharp face
  /// before a soft wall is not blurred, and neither is a clear sky or the moon,
  /// because they have too few edges to tell.
  final bool isBlurred;

  /// Nothing can be made out on it, as in a pocket.
  final bool isDark;

  bool get isPoor => isBlurred || isDark;

  static const int _smallestSide = 200;

  /// Edges are looked for along lines of so many pixels.
  static const int _across = 24;
  static const int _slanting = 17;

  /// Less than this between the lightest and the darkest pixel is no edge.
  static const int _edge = 30;

  /// So much of the photo must have edges, in every direction.
  static const double _leastEdges = 0.04;

  /// Which part of an edge's height the steepest step takes: about 0.35 on a
  /// sharp photo. All four directions are measured, because a hand that shakes
  /// blurs mostly one.
  static const double _softIn = 0.17;
  static const double _softAtBest = 0.26;
  static const double _shaken = 0.125;

  /// The lightest part of a dark photo, from 0 to 255.
  static const int _dark = 30;

  /// Reads a preview of opaque RGBA pixels, the right way up. Null when it is
  /// too small.
  static PhotoQuality? fromRgba(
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
    if (math.min(width, height) < _smallestSide) return null;
    final light = _withoutGrain(rgba, width, height);
    final isDark = _lightestPart(light, width, height) <= _dark;
    final steps = <double>[];
    var hasEdges = true;
    for (final (right, down) in const [(1, 0), (0, 1), (1, 1), (-1, 1)]) {
      final (:step, :share) = _steepness(light, width, height, right, down);
      steps.add(step);
      if (share < _leastEdges) hasEdges = false;
    }
    final least = steps.reduce(math.min), most = steps.reduce(math.max);
    return PhotoQuality(
      sharpness: steps.fold(0.0, (sum, step) => sum + step) / steps.length,
      isBlurred:
          !isDark &&
          hasEdges &&
          (least < _softIn && most < _softAtBest || least < _shaken),
      isDark: isDark,
    );
  }

  /// Brightness, each pixel mixed a little with those around it.
  static Uint8List _withoutGrain(Uint8List rgba, int width, int height) {
    final own = Uint8List(width * height);
    for (var i = 0; i < own.length; i++) {
      own[i] =
          (299 * rgba[i * 4] + 587 * rgba[i * 4 + 1] + 114 * rgba[i * 4 + 2]) ~/
          1000;
    }
    final mixed = Uint8List.fromList(own);
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final at = y * width + x, above = at - width, below = at + width;
        mixed[at] =
            (own[above - 1] +
                own[above + 1] +
                own[below - 1] +
                own[below + 1] +
                2 * (own[above] + own[below] + own[at - 1] + own[at + 1]) +
                4 * own[at] +
                8) >>
            4;
      }
    }
    return mixed;
  }

  static int _lightestPart(Uint8List light, int width, int height) {
    const side = 8;
    var lightest = 0;
    for (var y = 0; y + side <= height; y += side) {
      for (var x = 0; x + side <= width; x += side) {
        var sum = 0;
        for (var j = 0; j < side; j++) {
          for (var i = 0; i < side; i++) {
            sum += light[(y + j) * width + x + i];
          }
        }
        lightest = math.max(lightest, sum ~/ (side * side));
      }
    }
    return lightest;
  }

  /// Follows short lines in one direction. [share] is how many of them have an
  /// edge, and one line in ten of those has a steeper [step].
  static ({double step, double share}) _steepness(
    Uint8List light,
    int width,
    int height,
    int right,
    int down,
  ) {
    final length = right == 0 || down == 0 ? _across : _slanting;
    final onward = down * width + right;
    final reachX = right * (length - 1), reachY = down * (length - 1);
    final counts = List<int>.filled(_parts + 1, 0);
    var lines = 0, edges = 0;
    const margin = 2;
    // Lines begin closer together across than along, or thin edges are missed.
    final int stepX = right == 0 ? 2 : length ~/ 2;
    final int stepY = right == 0 ? length ~/ 2 : 2;
    for (var y = margin; y + reachY < height - margin; y += stepY) {
      for (
        int x = margin + math.max(0, -reachX);
        x + reachX < width - margin && x < width - margin;
        x += stepX
      ) {
        var at = y * width + x;
        var least = 255, most = 0, steepest = 0;
        int before = light[at], beforeThat = before;
        for (var i = 0; i < length; i++, at += onward) {
          final value = light[at];
          if (value < least) least = value;
          if (value > most) most = value;
          final step = i < 2 ? 0 : (value - beforeThat).abs();
          if (step > steepest) steepest = step;
          beforeThat = before;
          before = value;
        }
        lines++;
        if (most - least < _edge) continue;
        edges++;
        counts[steepest * _parts ~/ (2 * (most - least))]++;
      }
    }
    if (edges == 0) return (step: 0, share: 0);
    var steeper = edges ~/ 10;
    var part = _parts;
    while (part > 0 && counts[part] <= steeper) {
      steeper -= counts[part--];
    }
    return (step: part / _parts, share: edges / lines);
  }

  /// A step is counted in so many parts of its edge.
  static const int _parts = 1000;
}
