import 'package:app/l10n/app_text.dart';
import 'package:app/src/state/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'settings_test.dart' show button, gallery, openSettings, start;

// Gujarati, Bengali, Tamil and Telugu are written but wait for a native speaker
// (B19). Until one is moved into `languages`, nobody can meet it by chance.
void main() {
  testWidgets('a phone set to Tamil opens in English', (tester) async {
    tester.platformDispatcher.localesTestValue = const <Locale>[Locale('ta')];
    await start(tester, locale: null);
    final english = await AppText.delegate.load(const Locale('en'));
    expect(button(english.welcomeButton), findsOneWidget);
  });

  testWidgets('Welcome offers none of the waiting languages', (tester) async {
    await start(tester);
    for (final name in waitingForReader.values) {
      expect(find.text(name), findsNothing, reason: name);
    }
  });

  testWidgets('Settings offers none of the waiting languages', (tester) async {
    await start(tester, engine: gallery());
    await openSettings(tester);
    for (final name in waitingForReader.values) {
      expect(find.text(name), findsNothing, reason: name);
    }
    for (final name in languages.values) {
      expect(find.text(name), findsWidgets, reason: name);
    }
  });

  test('no language is both offered and waiting', () {
    expect(
      languages.keys.toSet().intersection(waitingForReader.keys.toSet()),
      isEmpty,
    );
  });
}
