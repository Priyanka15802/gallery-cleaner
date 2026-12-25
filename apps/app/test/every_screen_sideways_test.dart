import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'support/holds.dart';
import 'support/visit.dart';

/// Phones lying on their side.
/// Beside `every_screen_test.dart`, so that both run at the same time.
const List<Look> looks = <Look>[
  Look(locale: Locale('en'), size: Size(740, 360)),
  Look(locale: Locale('hi'), size: Size(740, 360)),
  Look(locale: Locale('en'), textScale: 2, size: Size(740, 360)),
  Look(locale: Locale('hi'), textScale: 2, size: Size(740, 360)),
  Look(locale: Locale('mr'), textScale: 2, size: Size(740, 360)),
  Look(locale: Locale('en'), textScale: 2, size: Size(568, 320)),
  Look(locale: Locale('hi'), textScale: 2, size: Size(568, 320)),
];

void main() {
  setUpAll(loadFonts);
  everyScreenHolds(looks);
}
