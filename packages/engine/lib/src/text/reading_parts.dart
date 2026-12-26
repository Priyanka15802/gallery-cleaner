import 'dart:math' as math;
import 'dart:typed_data';

/// Finds where the words of an image can be cut in two without cutting a line,
/// so that a paper is known from its upper part. Reading takes longest on
/// papers, about as long for each line as for a whole card.
///
/// Gives a place from 0 to 1 down the preview. Null when there are too few
/// lines to gain from it, or no clear row across the image.
double? placeToCut(Uint8List rgba, {required int width, required int height}) {
  // Clear rows are of one brightness, whatever it is. The edges are left out,
  // because of frames.
  final from = (width * 0.05).round(), to = width - from;
  final isClear = List<bool>.filled(height, false);
  for (var y = 0; y < height; y++) {
    var darkest = 255, lightest = 0;
    for (var x = from; x < to; x++) {
      final at = (y * width + x) * 4;
      final grey =
          (299 * rgba[at] + 587 * rgba[at + 1] + 114 * rgba[at + 2]) ~/ 1000;
      darkest = math.min(darkest, grey);
      lightest = math.max(lightest, grey);
    }
    isClear[y] = lightest - darkest <= _clear;
  }

  // Bands of clear rows that have ink above them, with the lines counted.
  final cuts = <({int lines, double place})>[];
  var lines = 0;
  for (var y = 0; y < height;) {
    var end = y;
    while (end < height && isClear[end] == isClear[y]) {
      end++;
    }
    if (!isClear[y]) {
      lines++;
    } else if (lines > 0 && end < height && end - y >= 2) {
      cuts.add((lines: lines, place: (y + end) / 2 / height));
    }
    y = end;
  }
  if (lines < _fewestLines) return null;
  for (final cut in cuts) {
    if (cut.lines >= _linesAbove && cut.place >= _highest) {
      return cut.place <= _lowest ? cut.place : null;
    }
  }
  return null;
}

const int _clear = 24;
const int _fewestLines = 5;
const int _linesAbove = 2;
const double _highest = 0.2;
const double _lowest = 0.6;
