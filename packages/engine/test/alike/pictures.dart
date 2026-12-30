import 'dart:math';
import 'dart:typed_data';

import 'package:engine/src/alike/own_photo_source.dart';

/// A pretend photo: soft hills of light in many sizes, different for each [seed].
/// [moveX], [moveY] and [turn] act out a hand that has moved, and [guest] puts
/// somebody of that colour in front.
PhotoPixels photo(
  int seed, {
  int width = 512,
  int height = 384,
  double moveX = 0,
  double moveY = 0,
  double turn = 0,
  double light = 1,
  int? guest,
  double guestSize = 0.2,
}) {
  final random = Random(seed);
  final waves = <List<double>>[
    for (final length in <double>[160, 90, 60, 40, 28, 20])
      for (var i = 0; i < 3; i++)
        <double>[
          2 * pi / length * cos(random.nextDouble() * 2 * pi),
          2 * pi / length * sin(random.nextDouble() * 2 * pi),
          random.nextDouble() * 2 * pi,
          4.0 + random.nextInt(9),
        ],
  ];
  final rgba = Uint8List(width * height * 4);
  final (c, s) = (cos(turn), sin(turn));
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final dx = x - width / 2, dy = y - height / 2;
      final u = c * dx - s * dy + moveX, v = s * dx + c * dy + moveY;
      var sum = 0.0;
      for (final [a, b, start, high] in waves) {
        sum += high * sin(a * u + b * v + start);
      }
      // Two levels with steep edges between them, as things have.
      var value = 120 + sum + (sum / 8).clamp(-1, 1) * 35;
      var (r, g, b) = (value, value * 0.9, value * 0.8);
      if (guest != null &&
          u.abs() < guestSize * width / 4 &&
          (v - height * 0.2).abs() < guestSize * height) {
        value = (guest * 37 + (v / 9).floor() * (guest + 2) * 53) % 200;
        (r, g, b) = (value, 200 - value, guest * 60.0 % 256);
      }
      final at = (y * width + x) * 4;
      rgba[at] = (r * light).round().clamp(0, 255);
      rgba[at + 1] = (g * light).round().clamp(0, 255);
      rgba[at + 2] = (b * light).round().clamp(0, 255);
      rgba[at + 3] = 255;
    }
  }
  return (rgba: rgba, width: width, height: height);
}

/// Averages over [across] by [down] pixels.
PhotoPixels blurred(PhotoPixels from, int across, int down) {
  final (:rgba, :width, :height) = from;
  final to = Uint8List(rgba.length);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      for (var channel = 0; channel < 4; channel++) {
        var sum = 0, n = 0;
        for (var j = max(0, y - down); j <= min(height - 1, y + down); j += 2) {
          for (
            var i = max(0, x - across);
            i <= min(width - 1, x + across);
            i += 2
          ) {
            sum += rgba[(j * width + i) * 4 + channel];
            n++;
          }
        }
        to[(y * width + x) * 4 + channel] = sum ~/ n;
      }
    }
  }
  return (rgba: to, width: width, height: height);
}

/// White, with lines of small print.
PhotoPixels paper() {
  const width = 512, height = 384;
  final rgba = Uint8List(width * height * 4)
    ..fillRange(0, width * height * 4, 250);
  for (var y = 40; y < 340; y += 20) {
    for (var x = 50; x < 460; x++) {
      if (x % 7 > 4) continue;
      for (var j = 0; j < 6; j++) {
        rgba.fillRange(
          ((y + j) * width + x) * 4,
          ((y + j) * width + x) * 4 + 3,
          20,
        );
      }
    }
  }
  return (rgba: rgba, width: width, height: height);
}
