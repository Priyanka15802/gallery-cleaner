import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'support/holds.dart';
import 'support/visit.dart';

/// Tablets, open foldables and windows on a large screen.
/// Beside `every_screen_test.dart`, so that both run at the same time.
const List<Look> looks = <Look>[
  Look(locale: Locale('en'), size: Size(600, 960)),
  Look(locale: Locale('hi'), textScale: 2, size: Size(600, 960)),
  Look(locale: Locale('mr'), textScale: 2, size: Size(600, 960)),
  Look(locale: Locale('en'), size: Size(840, 720)),
  Look(locale: Locale('en'), textScale: 2, size: Size(840, 720)),
  Look(locale: Locale('hi'), textScale: 2, size: Size(840, 720)),
  Look(locale: Locale('mr'), textScale: 2, size: Size(840, 720)),
  Look(locale: Locale('hi'), size: Size(1280, 800)),
  Look(locale: Locale('en'), textScale: 2, size: Size(1280, 800)),
  Look(locale: Locale('mr'), textScale: 2, size: Size(1280, 800)),
];

void main() {
  setUpAll(loadFonts);
  everyScreenHolds(looks);
}
