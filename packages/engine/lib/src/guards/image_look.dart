import 'dart:math' as math;
import 'dart:typed_data';

/// What the pixels of a small preview say, without reading any words.
final class ImageLook {
  const ImageLook({
    required this.flatShare,
    this.isPlainAndLight = false,
    this.isPage = false,
  });

  /// Too little to go by. It counts as a photo.
  static const ImageLook unknown = ImageLook(flatShare: 0);

  /// The longer side of the preview. The limits below were measured at this
  /// size, so use it for every image.
  static const int previewSide = 256;

  static const int _smallestSide = 64;

  /// From 0 to 1: how many neighbouring pixels are equally bright. A camera
  /// leaves grain and texture nearly everywhere. Drawn cards are smooth, but so
  /// is a clear sky, so this alone never proves that an image is a card.
  final double flatShare;

  /// Mostly one pale colour, like paper. ID cards are, and so are some
  /// greetings.
  final bool isPlainAndLight;

  /// A light, plain page with several lines of small print, in any language:
  /// a bill, a report, a letter, a notice.
  final bool isPage;

  /// Smooth enough to be a drawn card.
  bool get isSmooth => flatShare >= 0.7;

  /// Reads a preview of opaque RGBA pixels, the right way up.
  static ImageLook fromRgba(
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
    if (math.min(width, height) < _smallestSide) return unknown;

    final brightness = Uint8List(width * height);
    final colourfulness = Uint8List(width * height);
    for (var i = 0; i < brightness.length; i++) {
      final r = rgba[i * 4], g = rgba[i * 4 + 1], b = rgba[i * 4 + 2];
      brightness[i] = (299 * r + 587 * g + 114 * b) ~/ 1000;
      colourfulness[i] =
          math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));
    }
    final paper = _median(brightness);
    final isPlainAndLight =
        paper >= _lightPaper &&
        _median(colourfulness) <= _palePaper &&
        brightness.where((b) => (b - paper).abs() <= 20).length >=
            _plainPaper * brightness.length;
    return ImageLook(
      flatShare: _flatShare(brightness, width, height),
      isPlainAndLight: isPlainAndLight,
      isPage:
          isPlainAndLight && _hasSmallPrint(brightness, width, height, paper),
    );
  }

  static double _flatShare(Uint8List brightness, int width, int height) {
    var across = 0, down = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final at = y * width + x;
        if (x + 1 < width && (brightness[at] - brightness[at + 1]).abs() <= 1) {
          across++;
        }
        if (y + 1 < height &&
            (brightness[at] - brightness[at + width]).abs() <= 1) {
          down++;
        }
      }
    }
    return (across / ((width - 1) * height) + down / (width * (height - 1))) /
        2;
  }

  static const int _lightPaper = 185;
  static const int _palePaper = 40;
  static const double _plainPaper = 0.7;
  static const int _linesOnAPage = 4;

  static bool _hasSmallPrint(
    Uint8List brightness,
    int width,
    int height,
    int paper,
  ) {
    // Three columns, because a page often has a stamp, a photo or a code on
    // one side. The edges are left out, because cards have frames there.
    final left = (width * 0.08).round();
    final column = (width - 2 * left) ~/ 3;
    for (var i = 0; i < 3; i++) {
      final lines = _linesOfSmallPrint(
        brightness,
        width,
        height,
        paper: paper,
        from: left + i * column,
        to: left + (i + 1) * column,
      );
      if (lines >= _linesOnAPage) return true;
    }
    return false;
  }

  static int _median(Uint8List values) {
    final counts = List<int>.filled(256, 0);
    for (final value in values) {
      counts[value]++;
    }
    var seen = 0;
    for (var value = 0; value < 256; value++) {
      seen += counts[value];
      if (seen * 2 >= values.length) return value;
    }
    return 255;
  }

  /// Bands of ink with clear paper above and below, no higher than small print.
  static int _linesOfSmallPrint(
    Uint8List brightness,
    int width,
    int height, {
    required int paper,
    required int from,
    required int to,
  }) {
    final highest = math.max(width, height) * 0.035;
    var lines = 0;
    var inkRows = 0;
    for (var y = 0; y <= height; y++) {
      var ink = 0;
      if (y < height) {
        for (var x = from; x < to; x++) {
          if ((brightness[y * width + x] - paper).abs() > 32) ink++;
        }
      }
      if (ink >= 2) {
        inkRows++;
      } else {
        if (inkRows > 0 && inkRows <= highest) lines++;
        inkRows = 0;
      }
    }
    return lines;
  }
}
