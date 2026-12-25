import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  for (final look in looks) {
    testWidgets('every screen holds: $look', (tester) async {
      final spoken = tester.ensureSemantics();
      final problems = <String>[];

      void note(String name, Object? problem) {
        if (problem != null) problems.add('$name: $problem');
      }

      await visitScreens(tester, look, (name) async {
        note(name, tester.takeException());
        for (final problem in cutWords()) {
          note(name, problem);
        }
        // So tall that everything is in sight, because the rules below only
        // look at what is on the screen.
        tester.view.physicalSize = Size(look.size.width, 5000);
        await tester.pump();
        note(name, tester.takeException());
        for (final problem in cutWords()) {
          note(name, problem);
        }
        for (final rule in <AccessibilityGuideline>[
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final result = await rule.evaluate(tester);
          if (!result.passed) note(name, result.reason);
        }
        tester.view.physicalSize = look.size;
        await tester.pump();
      });
      spoken.dispose();
      expect(problems.toSet().join('\n'), isEmpty);
    });
  }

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

/// Texts that lost their end, or have a word broken in the middle.
Iterable<String> cutWords() sync* {
  for (final element in find.byType(RichText).evaluate()) {
    final box = element.renderObject;
    if (box is! RenderParagraph || !box.hasSize) continue;
    final words = box.text.toPlainText();
    if (box.didExceedMaxLines) yield 'cut off: "$words"';
    // A web address has no spaces, so it may go on in the next line.
    if (words.startsWith('https://')) continue;
    if (box.getMinIntrinsicWidth(double.infinity) > box.size.width + 0.5) {
      yield 'a word is broken: "$words"';
    }
  }
}
