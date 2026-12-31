import 'dart:math' as math;
import 'dart:typed_data';

/// Which part of a scene a photo shows. All frames of one moment are measured in
/// the pixels of its first shot. A shot is laid only over that one and the latest,
/// so [isCompared] says whether the first one shows all of it.
typedef Frame = ({
  double left,
  double top,
  double right,
  double bottom,
  bool isCompared,
});

/// Whether [frame] shows nothing at its edges that [other], of the same moment,
/// does not show too. Two shots can both reach further than the first, and then
/// nobody has compared what they show there. So that counts as something more.
bool isWithin(Frame frame, Frame other) =>
    frame.isCompared && _reachesNoFurther(frame, other);

/// But for a strip of a thirtieth of the photo. Somebody may stand in a wider
/// one.
bool _reachesNoFurther(Frame frame, Frame other) {
  const strip = MomentPrint.previewSide / 32;
  return frame.left >= other.left - strip &&
      frame.top >= other.top - strip &&
      frame.right <= other.right + strip &&
      frame.bottom <= other.bottom + strip;
}

/// What one of the person's own photos looks like, to tell whether another shot
/// shows the same moment.
///
/// `ImageFingerprint` cannot tell: a hand that moves by a finger's width between
/// two shots changes too many of its cells, and somebody else in front of the
/// same wall changes too few. So here one photo is laid over the other, and then
/// every small square has to show the same, wherever it is.
final class MomentPrint {
  MomentPrint._(
    this.width,
    this.height,
    this._light,
    this._half,
    this._blue,
    this._red,
  );

  /// The longer side of the preview. The limits below were measured at this
  /// size, so use it for every photo.
  static const int previewSide = 256;

  static const int _smallestSide = 96;

  /// Squares that have to agree. Somebody at the other end of a street is about
  /// as large as one.
  static const int _square = 16;

  /// They overlap, so that a face never lies on the edge of each.
  static const int _apart = 8;

  /// How far a square may be from where the whole photo has moved to, because
  /// what is near moves more than what is far.
  static const int _stray = 3;

  /// A square with this much of it changed shows something else. From 0, nothing
  /// in common, to 1.
  static const double _least = 0.85;

  /// Less than this is noise and not a difference.
  static const double _noise = 6;

  /// How much lighter or darker one square may be than the others are.
  static const double _mostLight = 25;
  static const double _mostColour = 14;

  final int width;
  final int height;
  final Uint8List _light;

  /// Half as wide and half as high.
  final Uint8List _half;
  final Uint8List _blue;
  final Uint8List _red;

  /// Reads a preview of opaque RGBA pixels, the right way up. Null when it is
  /// too small.
  static MomentPrint? fromRgba(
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
    final light = Uint8List(width * height);
    final blue = Uint8List(width * height);
    final red = Uint8List(width * height);
    for (var i = 0; i < light.length; i++) {
      final r = rgba[i * 4], g = rgba[i * 4 + 1], b = rgba[i * 4 + 2];
      final y = (299 * r + 587 * g + 114 * b) ~/ 1000;
      light[i] = y;
      blue[i] = (128 + (b - y) * 0.564).round().clamp(0, 255);
      red[i] = (128 + (r - y) * 0.713).round().clamp(0, 255);
    }
    // Grass and hair never fall on the same pixels twice.
    final soft = _softened(_softened(light, width, height), width, height);
    final half = Uint8List((width ~/ 2) * (height ~/ 2));
    for (var y = 0; y < height ~/ 2; y++) {
      for (var x = 0; x < width ~/ 2; x++) {
        final at = 2 * y * width + 2 * x;
        half[y * (width ~/ 2) + x] =
            (soft[at] +
                soft[at + 1] +
                soft[at + width] +
                soft[at + width + 1]) ~/
            4;
      }
    }
    return MomentPrint._(width, height, soft, half, blue, red);
  }

  static Uint8List _softened(Uint8List from, int width, int height) {
    final to = Uint8List(from.length);
    for (var y = 0; y < height; y++) {
      final top = math.max(0, y - 1), bottom = math.min(height - 1, y + 1);
      for (var x = 0; x < width; x++) {
        final left = math.max(0, x - 1), right = math.min(width - 1, x + 1);
        var sum = 0;
        for (var j = top; j <= bottom; j++) {
          for (var i = left; i <= right; i++) {
            sum += from[j * width + i];
          }
        }
        to[y * width + x] = sum ~/ ((bottom - top + 1) * (right - left + 1));
      }
    }
    return to;
  }

  /// True when both are shots of one moment, held a little differently. Mostly
  /// false when somebody has moved: rather one group too few than two people in
  /// one.
  bool looksLike(MomentPrint other) => frameOf(other) != null;

  Frame get frame => (
    left: 0,
    top: 0,
    right: width.toDouble(),
    bottom: height.toDouble(),
    isCompared: true,
  );

  /// What [other] shows, in the pixels of this photo. Null when they do not look
  /// alike. What is outside of this photo was not compared.
  Frame? frameOf(MomentPrint other) {
    final shape = width / height, otherShape = other.width / other.height;
    if ((shape - otherShape).abs() > 0.03 * shape) return null;
    final move = _moveTo(other);
    if (move == null) return null;

    // How far a square may be out of the other photo. More than that, and
    // nobody knows what is there.
    var unseen = 0, seen = 0;
    for (var y = 0; y + _square <= height; y += _apart) {
      for (var x = 0; x + _square <= width; x += _apart) {
        final (dx, dy) = move.at(x + _square / 2, y + _square / 2);
        final toX = x + dx.round(), toY = y + dy.round();
        if (_agrees(other, x, y, toX, toY, move.lighter)) {
          seen++;
        } else if (toX < 0 ||
            toY < 0 ||
            toX + _square > other.width ||
            toY + _square > other.height) {
          // A part of it is outside of the other photo.
          unseen++;
        } else {
          return null;
        }
      }
    }
    if (seen <= 3 * unseen) return null;
    // The middle of each side. The photo may be turned a little.
    final w = other.width.toDouble(), h = other.height.toDouble();
    Frame shown({required bool isCompared}) => (
      left: move.back(0, h / 2).$1,
      top: move.back(w / 2, 0).$2,
      right: move.back(w, h / 2).$1,
      bottom: move.back(w / 2, h).$2,
      isCompared: isCompared,
    );
    return shown(
      isCompared: _reachesNoFurther(shown(isCompared: false), frame),
    );
  }

  /// Whether the square at [x] and [y] is on the other photo, close to [toX] and
  /// [toY].
  bool _agrees(
    MomentPrint other,
    int x,
    int y,
    int toX,
    int toY,
    double lighter,
  ) {
    const n = _square * _square;
    final (sum, squares) = _sums(_light, width, x, y);
    final mean = sum / n;
    final spread = squares / n - mean * mean;
    var least = double.infinity, likeness = 0.0, difference = 0.0;
    var bestX = 0, bestY = 0;
    final lastX = math.min(toX + _stray, other.width - _square);
    final lastY = math.min(toY + _stray, other.height - _square);
    for (var atY = math.max(0, toY - _stray); atY <= lastY; atY++) {
      for (var atX = math.max(0, toX - _stray); atX <= lastX; atX++) {
        final (otherSum, otherSquares) = _sums(
          other._light,
          other.width,
          atX,
          atY,
        );
        var products = 0;
        for (var j = 0; j < _square; j++) {
          var a = (y + j) * width + x;
          var b = (atY + j) * other.width + atX;
          for (var i = 0; i < _square; i++) {
            products += _light[a++] * other._light[b++];
          }
        }
        final otherMean = otherSum / n;
        final otherSpread = otherSquares / n - otherMean * otherMean;
        final common = products / n - mean * otherMean;
        final left = spread + otherSpread - 2 * common;
        if (left >= least) continue;
        least = left;
        likeness = common / math.sqrt((spread + 1) * (otherSpread + 1));
        difference = otherMean - mean;
        (bestX, bestY) = (atX, atY);
      }
    }
    if (least == double.infinity) return false;
    if (likeness < _least && least > _noise * _noise) return false;
    if ((difference - lighter).abs() > _mostLight) return false;
    double colour(Uint8List own, Uint8List others) =>
        (_sums(own, width, x, y).$1 -
                _sums(others, other.width, bestX, bestY).$1)
            .abs() /
        n;
    return colour(_blue, other._blue) <= _mostColour &&
        colour(_red, other._red) <= _mostColour;
  }

  static (int, int) _sums(Uint8List of, int width, int x, int y) {
    var sum = 0, squares = 0;
    for (var j = 0; j < _square; j++) {
      var at = (y + j) * width + x;
      for (var i = 0; i < _square; i++) {
        final value = of[at++];
        sum += value;
        squares += value * value;
      }
    }
    return (sum, squares);
  }

  /// How far the camera's view may have moved, in pixels of the half: a sixth of
  /// the photo.
  static const int _furthest = 20;

  /// Looks for some squares of this photo on the other one. Where most of them
  /// have gone says how the camera has moved, turned and come closer.
  _Move? _moveTo(MomentPrint other) {
    final w = width ~/ 2, h = height ~/ 2;
    final otherW = other.width ~/ 2, otherH = other.height ~/ 2;
    const n = _square * _square;
    final found = <({double x, double y, double dx, double dy})>[];
    final lighter = <double>[];
    final (columns, rows) = w > h ? (6, 4) : (4, 6);
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final x = (column + 1) * (w - _square) ~/ (columns + 1);
        final y = (row + 1) * (h - _square) ~/ (rows + 1);
        final (sum, squares) = _sums(_half, w, x, y);
        final mean = sum / n, spread = squares / n - mean * mean;
        // Nothing on it that could be found again.
        if (spread < 40) continue;
        var best = 0.0, moveX = 0, moveY = 0, difference = 0.0;
        for (var dy = -_furthest; dy <= _furthest; dy++) {
          if (y + dy < 0 || y + dy + _square > otherH) continue;
          for (var dx = -_furthest; dx <= _furthest; dx++) {
            if (x + dx < 0 || x + dx + _square > otherW) continue;
            var otherSum = 0, otherSquares = 0, products = 0;
            for (var j = 0; j < _square; j++) {
              var a = (y + j) * w + x, b = (y + dy + j) * otherW + x + dx;
              for (var i = 0; i < _square; i++) {
                final value = other._half[b++];
                otherSum += value;
                otherSquares += value * value;
                products += _half[a++] * value;
              }
            }
            final otherMean = otherSum / n;
            final otherSpread = otherSquares / n - otherMean * otherMean;
            final likeness =
                (products / n - mean * otherMean) /
                math.sqrt((spread + 1) * (otherSpread + 1));
            if (likeness <= best) continue;
            best = likeness;
            (moveX, moveY) = (dx, dy);
            difference = otherMean - mean;
          }
        }
        if (best < _least) continue;
        lighter.add(difference);
        found.add((
          x: 2.0 * x + _square,
          y: 2.0 * y + _square,
          dx: 2.0 * moveX,
          dy: 2.0 * moveY,
        ));
      }
    }
    if (found.length < 4) return null;
    lighter.sort();
    return _Move.through(found, lighter[lighter.length ~/ 2]);
  }
}

/// How one photo lies on another: moved, turned and larger by a little.
final class _Move {
  const _Move(this._a, this._b, this._x, this._y, this.lighter);

  final double _a, _b, _x, _y;

  /// How much lighter the other photo is as a whole.
  final double lighter;

  (double, double) at(double x, double y) =>
      (_a * x - _b * y + _x, _b * x + _a * y + _y);

  /// Where a place on the other photo is on this one.
  (double, double) back(double x, double y) {
    final c = 1 + _a, s = _b, size = c * c + s * s;
    final dx = x - _x, dy = y - _y;
    return ((c * dx + s * dy) / size, (c * dy - s * dx) / size);
  }

  /// The one that most of [points] agree on. Null when fewer than half do.
  static _Move? through(
    List<({double x, double y, double dx, double dy})> points,
    double lighter,
  ) {
    const near = 4.0;
    bool fits(_Move move, ({double x, double y, double dx, double dy}) p) {
      final (dx, dy) = move.at(p.x, p.y);
      return (dx - p.dx).abs() <= near && (dy - p.dy).abs() <= near;
    }

    var agreeing = points.take(0).toList();
    for (var i = 0; i < points.length; i++) {
      for (var j = 0; j < i; j++) {
        final move = _fit([points[i], points[j]], lighter);
        if (move == null) continue;
        final those = points.where((p) => fits(move, p)).toList();
        if (those.length > agreeing.length) agreeing = those;
      }
    }
    if (agreeing.length < 4 || 2 * agreeing.length < points.length) return null;
    return _fit(agreeing, lighter);
  }

  /// Null when the points are too close together, or when it is more than a hand
  /// moves.
  static _Move? _fit(
    List<({double x, double y, double dx, double dy})> points,
    double lighter,
  ) {
    final n = points.length;
    double mean(
      double Function(({double x, double y, double dx, double dy})) of,
    ) => points.fold(0.0, (sum, p) => sum + of(p)) / n;
    final mx = mean((p) => p.x), my = mean((p) => p.y);
    final mdx = mean((p) => p.dx), mdy = mean((p) => p.dy);
    var size = 0.0, a = 0.0, b = 0.0;
    for (final p in points) {
      final x = p.x - mx, y = p.y - my;
      size += x * x + y * y;
      a += x * (p.dx - mdx) + y * (p.dy - mdy);
      b += x * (p.dy - mdy) - y * (p.dx - mdx);
    }
    if (size < 1000) return null;
    (a, b) = (a / size, b / size);
    if (a.abs() > 0.12 || b.abs() > 0.12) return null;
    return _Move(a, b, mdx - a * mx + b * my, mdy - b * mx - a * my, lighter);
  }
}
