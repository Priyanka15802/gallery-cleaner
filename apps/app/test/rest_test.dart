import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/ear.dart';
import 'support/visit.dart';

/// What Your forwards says while the search rests by itself.
void main() {
  setUpAll(loadFonts);

  const tick = Duration(seconds: 1);

  late AppText text;
  late PretendGallery phone;

  Future<void> begin(
    WidgetTester tester,
    Locale locale, {
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    text = await AppText.delegate.load(locale);
    phone = PretendGallery(
      count: 300,
      startAccess: PhotoAccess.full,
      tick: tick,
    );
    await tester.pumpWidget(
      GalleryApp(
        engine: phone,
        store: FakeStore(),
        reminders: FakeReminders(),
        locale: locale,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
  }

  Future<void> wait(WidgetTester tester, int ticks) async {
    for (var i = 0; i < ticks; i++) {
      await tester.pump(tick);
      await tester.pumpAndSettle();
    }
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  }

  Map<Shelf, Offset> places(WidgetTester tester) => <Shelf, Offset>{
    for (final e in find.byType(SizedBox).evaluate())
      if (e.widget.key case ValueKey<Shelf>(:final value))
        value: tester.getTopLeft(find.byKey(ValueKey<Shelf>(value))),
  };

  for (final locale in AppText.supportedLocales) {
    for (final scale in <double>[1, 2]) {
      testWidgets('says why it rests, and nothing moves: '
          '${locale.languageCode}, text ${scale.toInt()}x', (tester) async {
        await begin(tester, locale, textScale: scale);
        await wait(tester, 20);
        final before = places(tester);
        expect(before, isNotEmpty);
        expect(find.text(text.scanStill), findsOneWidget);

        for (final (rest, words) in <(ScanRest?, String)>[
          (ScanRest.phoneIsHot, text.scanPhoneWarm),
          (ScanRest.batteryIsLow, text.scanBatteryLow),
          (null, text.scanStill),
        ]) {
          phone.rest = rest;
          await wait(tester, 2);
          expect(find.text(words), findsOneWidget);
          for (final other in <String>[
            text.scanPhoneWarm,
            text.scanBatteryLow,
            text.scanStill,
          ]) {
            if (other != words) expect(find.text(other), findsNothing);
          }
          final now = places(tester);
          for (final MapEntry(key: shelf, value: place) in before.entries) {
            expect(now[shelf], place, reason: '${shelf.name}, $rest');
          }
        }
        await end(tester);
      });
    }
  }

  testWidgets('a screen reader hears the reason once, and not the end', (
    tester,
  ) async {
    final spoken = tester.ensureSemantics();
    await begin(tester, const Locale('en'));
    await wait(tester, 20);
    List<String> live() => <String>[
      for (final stop in stops(tester))
        if (stop.isLive) stop.words,
    ];
    expect(live(), isEmpty);

    phone.rest = ScanRest.phoneIsHot;
    await wait(tester, 2);
    // Phones speak again when a live part is new or its words change.
    final SemanticsNode first = tester.getSemantics(
      find.text(text.scanPhoneWarm),
    );
    for (var i = 0; i < 5; i++) {
      expect(live(), <String>[text.scanPhoneWarm]);
      expect(tester.getSemantics(find.text(text.scanPhoneWarm)).id, first.id);
      await wait(tester, 1);
    }

    phone.rest = null;
    await wait(tester, 2);
    expect(live(), isEmpty);
    await end(tester);
    spoken.dispose();
  });

  testWidgets('a shelf opens while the search rests', (tester) async {
    await begin(tester, const Locale('en'));
    await wait(tester, 20);
    phone.rest = ScanRest.batteryIsLow;
    await wait(tester, 2);
    final shelf = find.widgetWithText(
      ShelfTile,
      text.shelf(places(tester).keys.first),
    );
    await tester.ensureVisible(shelf);
    await tester.pumpAndSettle();
    await tester.tap(shelf);
    await wait(tester, 1);
    expect(find.byType(ReviewScreen), findsOneWidget);
    await end(tester);
  });
}
