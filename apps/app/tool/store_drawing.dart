import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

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

/// The gold of the icon, from the middle to the edge, and the letters on it.
const List<Color> _gold = <Color>[
  Color(0xFFFFD766),
  Color(0xFFFFC02F),
  Color(0xFFF5A41C),
];
const Color storeInk = Color(0xFF3A1D00);
const Color storeShade = Color(0x59461C00);

Future<ui.Image> loadPicture(String path) async {
  final codec = await ui.instantiateImageCodec(File(path).readAsBytesSync());
  return (await codec.getNextFrame()).image;
}

void paintGold(Canvas canvas, Size size) => canvas.drawRect(
  Offset.zero & size,
  Paint()
    ..shader = ui.Gradient.radial(
      size.center(Offset.zero),
      size.longestSide * 0.7,
      _gold,
      const <double>[0, 0.5, 1],
    ),
);

/// The camera and its cards as wide as [width], with a soft shadow.
void paintScene(Canvas canvas, ui.Image scene, Offset at, double width) {
  final from =
      Offset.zero & Size(scene.width.toDouble(), scene.height.toDouble());
  final to = at & Size(width, width * scene.height / scene.width);
  final blur = width * 0.011;
  canvas
    ..drawImageRect(
      scene,
      from,
      to.shift(Offset(0, width * 0.019)),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = const ColorFilter.mode(storeShade, BlendMode.srcIn)
        ..imageFilter = ui.ImageFilter.blur(
          sigmaX: blur,
          sigmaY: blur,
          tileMode: TileMode.decal,
        ),
    )
    ..drawImageRect(
      scene,
      from,
      to,
      Paint()..filterQuality = FilterQuality.medium,
    );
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
  FontWeight? weight,
}) {
  final style = KitType.title.copyWith(
    fontWeight: weight,
    // Heavy Latin letters can stand close. Devanagari needs room for its marks.
    height: weight == null || RegExp('[\u0900-\u097F]').hasMatch(words)
        ? null
        : 1.02,
  );
  for (var size = largest; size > 8; size *= 0.95) {
    final painter = TextPainter(
      text: TextSpan(
        text: words,
        style: style.copyWith(fontSize: size, color: color),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout(minWidth: box.width, maxWidth: box.width);
    final widest = words
        .split(RegExp(r'\s'))
        .map((word) => _widthOf(word, style.copyWith(fontSize: size)))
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

double _widthOf(String word, TextStyle style) => (TextPainter(
  text: TextSpan(text: word, style: style),
  textDirection: TextDirection.ltr,
)..layout()).width;
