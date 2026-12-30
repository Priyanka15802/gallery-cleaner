import 'dart:math' as math;
import 'dart:typed_data';

/// Whether a small photo seems to stand on a drawn picture, such as a child in a
/// round frame on a birthday card. The look for people can miss somebody who is
/// that small, and the picture as a whole is still smooth.
///
/// A drawn card has flat colour nearly everywhere, also between its letters. In a
/// photo the brightness changes from nearly every pixel to the next. So one small
/// square that is full of changes is enough. [rgba] is a preview with a longer
/// side of `ImageLook.previewSide`.
bool hasPhotoInside(Uint8List rgba, {required int width, required int height}) {
  if (math.min(width, height) < _square) return false;
  int brightness(int x, int y) {
    final at = (y * width + x) * 4;
    return (299 * rgba[at] + 587 * rgba[at + 1] + 114 * rgba[at + 2]) ~/ 1000;
  }

  // How many changes there are above and to the left of each place, so that a
  // square can be counted in one step.
  final changes = Int32List((width + 1) * (height + 1));
  for (var y = 0; y < height; y++) {
    var inRow = 0;
    for (var x = 0; x < width; x++) {
      final here = brightness(x, y);
      final isChange =
          x + 1 < width && (here - brightness(x + 1, y)).abs() > _change ||
          y + 1 < height && (here - brightness(x, y + 1)).abs() > _change;
      if (isChange) inRow++;
      changes[(y + 1) * (width + 1) + x + 1] =
          changes[y * (width + 1) + x + 1] + inRow;
    }
  }
  for (var y = 0; y + _square <= height; y += _step) {
    for (var x = 0; x + _square <= width; x += _step) {
      final top = y * (width + 1), foot = (y + _square) * (width + 1);
      final inside =
          changes[foot + x + _square] -
          changes[foot + x] -
          changes[top + x + _square] +
          changes[top + x];
      if (inside >= _full * _square * _square) return true;
    }
  }
  return false;
}

/// Small enough for a photo that takes a fifth of the picture's width.
const int _square = 16;
const int _step = 4;

/// Less than this is a gradient, or what pressing the video leaves behind.
const int _change = 4;

/// On 73 drawn test videos the fullest square had at most 0.87 on a card, with
/// fireworks behind letters, and at least 0.90 where a photo stood.
const double _full = 0.885;
