import 'package:app/src/state/phone_tired.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/holds.dart';
import 'support/visit.dart';

/// Letters a little larger than usual on the narrowest phones, where things
/// still stand side by side, and an iPhone's largest, which go on past double.
/// Here the phone is not tired, so that what moves is there too (C42).
final List<Look> looks = <Look>[
  for (final language in <String>['en', 'hi', 'mr']) ...<Look>[
    Look(
      locale: Locale(language),
      textScale: 1.3,
      size: const Size(320, 568),
      brightness: Brightness.dark,
    ),
    Look(locale: Locale(language), textScale: 2.35, size: const Size(375, 667)),
    Look(
      locale: Locale(language),
      textScale: 3.1,
      size: const Size(375, 667),
      brightness: Brightness.dark,
    ),
  ],
];

void main() {
  setUpAll(loadFonts);
  setUp(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(PhoneTired.phone, (_) async => false),
  );

  everyScreenHolds(
    looks,
    known: (look, name, problem) =>
        problem.startsWith('a word is broken') &&
        // At three times the size a long word is wider than the phone. Smaller
        // letters would be worse for whoever asked for these.
        (look.textScale > 3 ||
            // The Marathi word on the Bin button, for Claude Duet: see C42 in
            // docs/TRACK_C.md. Take this away with it.
            (look.locale.languageCode == 'mr' && name.startsWith('swipe'))),
  );

  for (final language in <String>['en', 'hi', 'mr']) {
    testWidgets('no word is broken in bold letters: $language', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(boldText: true);
      final problems = <String>{};
      await visitScreens(
        tester,
        Look(locale: Locale(language), textScale: 1.3),
        (name) async {
          if (tester.takeException() case final Object problem) {
            problems.add('$name: $problem');
          }
          if (language == 'mr' && name.startsWith('swipe')) return;
          for (final problem in cutWords()) {
            problems.add('$name: $problem');
          }
        },
      );
      expect(problems.join('\n'), isEmpty);
    });
  }
}
