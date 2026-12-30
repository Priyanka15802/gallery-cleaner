import 'dart:collection';
import 'dart:math' as math;
import 'dart:typed_data';

import '../scan/second_reading.dart';
import 'image_fingerprint.dart';

/// A small grey preview, for telling whether two images are the same picture
/// down to the words on it.
final class GreyPreview {
  GreyPreview._(this.width, this.height, this._grey);

  factory GreyPreview.fromRgba(
    Uint8List rgba, {
    required int width,
    required int height,
  }) {
    final grey = Uint8List(width * height);
    for (var i = 0; i < grey.length; i++) {
      grey[i] =
          (299 * rgba[i * 4] + 587 * rgba[i * 4 + 1] + 114 * rgba[i * 4 + 2]) ~/
          1000;
    }
    return GreyPreview._(width, height, grey);
  }

  final int width;
  final int height;
  final Uint8List _grey;

  /// How far any four neighbouring pixels may differ, from 0 to 255. Among the
  /// 58 changed copies of greetings in the test gallery the most was 14. A name
  /// added in letters as small as 1.5 in 100 of the image gave 62 or more.
  static const int maxDifference = 15;

  /// True when nothing was added, removed or written differently. A single
  /// letter that changed in tiny print can still go unseen.
  bool shows(GreyPreview other) {
    // A resize can round one side differently.
    if ((width - other.width).abs() > 2 || (height - other.height).abs() > 2) {
      return false;
    }
    final theirs = other._at(width, height);
    var above = Int16List(width);
    var here = Int16List(width);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        here[x] = _grey[y * width + x] - theirs[y * width + x];
        if (x == 0 || y == 0) continue;
        final sum = here[x] + here[x - 1] + above[x] + above[x - 1];
        if (sum.abs() > maxDifference * 4) return false;
      }
      (above, here) = (here, above);
    }
    return true;
  }

  Uint8List _at(int width, int height) {
    if (width == this.width && height == this.height) return _grey;
    final result = Uint8List(width * height);
    for (var y = 0; y < height; y++) {
      final fromY = _place(y, height, this.height);
      final top = fromY.floor();
      final bottom = math.min(top + 1, this.height - 1);
      for (var x = 0; x < width; x++) {
        final fromX = _place(x, width, this.width);
        final left = fromX.floor();
        final right = math.min(left + 1, this.width - 1);
        double across(int row) {
          final start = row * this.width;
          final a = _grey[start + left], b = _grey[start + right];
          return a + (b - a) * (fromX - left);
        }

        final a = across(top), b = across(bottom);
        result[y * width + x] = (a + (b - a) * (fromY - top)).round();
      }
    }
    return result;
  }

  static double _place(int at, int size, int otherSize) =>
      ((at + 0.5) * otherSize / size - 0.5).clamp(0, otherSize - 1).toDouble();
}

/// The words that gave the tick, and every reading when there was a second one
/// (`ImageReading.readings`).
typedef SeenWords = ({String text, List<AgainWords> readings});

/// The greetings that this search has read and ticked lately. Forwards come
/// many times, each saved anew with other bytes. When the same picture comes
/// again, its words are known.
final class SeenGreetings {
  /// About 10 MB. The same forward mostly arrives again within days, and the
  /// scan goes from day to day.
  static const int _most = 150;

  final Queue<({ImageFingerprint print, GreyPreview preview, SeenWords words})>
  _seen = Queue();

  void add(ImageFingerprint print, GreyPreview preview, SeenWords words) {
    _seen.addFirst((print: print, preview: preview, words: words));
    if (_seen.length > _most) _seen.removeLast();
  }

  /// The words on the same picture. Null when it has not been seen.
  SeenWords? wordsOn(ImageFingerprint print, GreyPreview preview) {
    for (final seen in _seen) {
      if (seen.print.looksLike(print) && seen.preview.shows(preview)) {
        return seen.words;
      }
    }
    return null;
  }
}
