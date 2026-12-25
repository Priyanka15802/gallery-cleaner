import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/holds.dart';
import 'support/visit.dart';

const List<Look> looks = <Look>[
  Look(locale: Locale('en')),
  Look(locale: Locale('hi'), brightness: ui.Brightness.dark),
  Look(locale: Locale('en'), textScale: 2, brightness: ui.Brightness.dark),
  Look(locale: Locale('hi'), textScale: 2),
  Look(locale: Locale('mr')),
  Look(locale: Locale('mr'), textScale: 2, brightness: ui.Brightness.dark),
  // The narrowest phones we may meet.
  Look(locale: Locale('en'), textScale: 2, size: Size(320, 568)),
  Look(locale: Locale('hi'), textScale: 2, size: Size(320, 568)),
  Look(locale: Locale('mr'), textScale: 2, size: Size(320, 568)),
  // Waiting for a native speaker, but already checked the same way. Tamil and
  // Telugu at double size on the narrowest phones still have words wider than
  // the screen; see docs/DECISIONS_B.md. They must pass before switching on.
  Look(locale: Locale('gu')),
  Look(locale: Locale('gu'), textScale: 2, size: Size(320, 568)),
  Look(locale: Locale('bn')),
  Look(locale: Locale('bn'), textScale: 2, size: Size(320, 568)),
  Look(locale: Locale('ta')),
  Look(locale: Locale('te')),
];

void main() {
  setUpAll(loadFonts);

  everyScreenHolds(looks);

  testWidgets('the other language is spoken as that language', (tester) async {
    final spoken = tester.ensureSemantics();
    await visitScreens(tester, const Look(locale: Locale('en')), (name) async {
      if (name != 'welcome') return;
      final button = tester
          .getSemantics(find.text('हिन्दी'))
          .getSemanticsData();
      expect((button.label, button.locale), ('हिन्दी', const Locale('hi')));
    });
    spoken.dispose();
  });
}
