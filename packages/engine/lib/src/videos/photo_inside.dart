import 'dart:math' as math;
import 'dart:typed_data';

/// Whether a small photo seems to stand on a drawn picture, such as a child in a
/// round frame on a birthday card. The look for people can miss somebody who is
/// that small, and the picture as a whole is still smooth.
///
/// A drawn card has flat colour nearly everywhere, also between its letters. In a
/// photo the brightness changes from nearly every pixel to the next. So one small
/// disc that is full of changes is enough. [rgba] is a preview with a longer side
/// of `ImageLook.previewSide`.
bool hasPhotoInside(Uint8List rgba, {required int width, required int height}) {
  if (math.min(width, height) < _across) return false;
  int brightness(int x, int y) {
    final at = (y * width + x) * 4;
    return (299 * rgba[at] + 587 * rgba[at + 1] + 114 * rgba[at + 2]) ~/ 1000;
  }

  // How many changes stand to the left of each place in its row, so that a row
  // of the disc can be counted in one step.
  final changes = Int32List((width + 1) * height);
  for (var y = 0; y < height; y++) {
    var inRow = 0;
    for (var x = 0; x < width; x++) {
      final here = brightness(x, y);
      final isChange =
          x + 1 < width && (here - brightness(x + 1, y)).abs() > _change ||
          y + 1 < height && (here - brightness(x, y + 1)).abs() > _change;
      if (isChange) inRow++;
      changes[y * (width + 1) + x + 1] = inRow;
    }
  }

  // Where each row of the disc begins. It ends as far from the other side.
  final begins = <int>[
    for (var row = 0; row < _across; row++) _beginOfRow(row),
  ];
  final places = begins.fold<int>(0, (sum, at) => sum + _across - 2 * at);
  for (var y = 0; y + _across <= height; y += _step) {
    for (var x = 0; x + _across <= width; x += _step) {
      var inside = 0;
      for (var row = 0; row < _across; row++) {
        final start = (y + row) * (width + 1) + x;
        inside +=
            changes[start + _across - begins[row]] -
            changes[start + begins[row]];
      }
      if (inside >= _full * places) return true;
    }
  }
  return false;
}

int _beginOfRow(int row) {
  const middle = (_across - 1) / 2;
  final off = row - middle;
  const radius = _across / 2;
  return (middle - math.sqrt(radius * radius - off * off)).ceil();
}

/// Small enough for a photo that takes a fifth of the picture's width, and large
/// enough that lines of small writing do not fill it.
const int _across = 26;
const int _step = 4;

/// Less than this is a gradient, or what pressing the video leaves behind.
const int _change = 4;

/// Each phone makes the preview smaller in its own way, and a sharper one shows
/// more changes. Over five ways, the drawn test videos had at least 0.81 where a
/// photo stood, and most cards stayed below 0.79.
const double _full = 0.79;
