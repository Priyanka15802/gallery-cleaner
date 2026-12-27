import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

// What the store pictures and the films share.

/// A test draws boxes instead of letters until the fonts are loaded.
Future<void> loadStoreFonts() async {
  final anek = FontLoader('packages/ui_kit/Anek')
    ..addFont(
      rootBundle.load('packages/ui_kit/fonts/Anek-Devanagari-Latin.ttf'),
    );
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await Future.wait(<Future<void>>[anek.load(), icons.load()]);
}

/// Words in the middle of [box], smaller when they would not fit, so that a
/// longer name needs no change here.
void writeInBox(
  Canvas canvas,
  String words,
  Rect box, {
  required double largest,
  required Color color,
  TextAlign align = TextAlign.center,
}) {
  for (var size = largest; size > 8; size *= 0.95) {
    final painter = TextPainter(
      text: TextSpan(
        text: words,
        style: KitType.title.copyWith(fontSize: size, color: color),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: box.width, maxWidth: box.width);
    final widest = words
        .split(RegExp(r'\s'))
        .map((word) => _widthOf(word, size))
        .reduce(max);
    if (painter.height > box.height || widest > box.width) continue;
    // As narrow as it goes without another line, so that no word is left
    // alone on the last one.
    final height = painter.height;
    var width = box.width;
    while (width * 0.97 > widest) {
      painter.layout(maxWidth: width * 0.97);
      if (painter.height > height) break;
      width *= 0.97;
    }
    painter.layout(minWidth: width, maxWidth: width);
    final left = align == TextAlign.left ? box.left : box.center.dx - width / 2;
    painter.paint(canvas, Offset(left, box.center.dy - painter.height / 2));
    return;
  }
  throw StateError('"$words" does not fit');
}

double _widthOf(String word, double size) => (TextPainter(
  text: TextSpan(
    text: word,
    style: KitType.title.copyWith(fontSize: size),
  ),
  textDirection: TextDirection.ltr,
)..layout()).width;
