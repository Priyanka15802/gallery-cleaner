import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/routes.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/ear.dart';
import 'support/move.dart';
import 'support/visit.dart';

/// What a screen reader says by itself when something changes, and what it
/// leaves alone. That every screen can be heard at all is checked in
/// `every_screen_test.dart`.
void main() {
  setUpAll(loadFonts);

  late AppText text;

  Future<void> open(WidgetTester tester, String route, [Object? to]) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: PretendGallery(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: Duration.zero,
        ),
        store: FakeStore(),
        reminders: FakeReminders(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(route, arguments: to)
        .ignore();
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  List<String> live(WidgetTester tester) => <String>[
    for (final stop in stops(tester))
      if (stop.isLive) stop.words,
  ];

  testWidgets('each tick says how many are ticked and how large they are', (
    tester,
  ) async {
    final spoken = tester.ensureSemantics();
    await open(tester, Routes.review, Shelf.goodMorning);
    int ticked() {
      final said = live(tester).single;
      expect(said, matches(RegExp(r'^\d+ images ticked\n\d+\u00A0MB$')));
      return int.parse(said.split(' ').first);
    }

    final before = ticked();
    await tap(tester, find.byType(ImageTile).first);
    expect(ticked(), before - 1);
    await tap(tester, find.widgetWithText(KitButton, text.reviewUntickAll));
    expect(live(tester), <String>[text.reviewPicked(0, '0')]);
    spoken.dispose();
  });

  testWidgets('each festival has its own "Untick all"', (tester) async {
    final spoken = tester.ensureSemantics();
    await open(tester, Routes.review, Shelf.festivals);
    expect(
      stops(tester).map((stop) => stop.words),
      contains('Untick all. Christmas 2026'),
    );
    spoken.dispose();
  });

  testWidgets('the tick in the large view is news only once it was pressed', (
    tester,
  ) async {
    final spoken = tester.ensureSemantics();
    await open(tester, Routes.review, Shelf.goodMorning);
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(live(tester), isEmpty);
    await tap(tester, find.widgetWithText(KitButton, text.reviewUntickOne));
    expect(live(tester), <String>[text.reviewTickOne]);
    await tap(tester, find.widgetWithText(KitButton, text.reviewKeep));
    expect(live(tester), <String>[text.guardKeptByUser]);
    spoken.dispose();
  });

  testWidgets('the bin says how many will come back, once one is picked', (
    tester,
  ) async {
    final spoken = tester.ensureSemantics();
    await open(tester, Routes.review, Shelf.goodMorning);
    await tap(tester, moveButton(text));
    // The space above the question closes it, and says so.
    expect(stops(tester).map((stop) => stop.words), contains('Close'));
    await tap(tester, moveButton(text).last);
    await tap(tester, find.widgetWithText(KitButton, text.doneMore));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.widgetWithText(TextButton, text.binTitle));
    expect(live(tester), isNot(contains(text.binRestoreAll)));
    await tap(tester, find.byType(ImageTile).first);
    expect(live(tester), contains(text.binRestoreSome(1, '1')));
    await tap(tester, find.byType(ImageTile).first);
    expect(live(tester), contains(text.binRestoreAll));
    spoken.dispose();
  });

  testWidgets('Settings speaks only when it has an answer', (tester) async {
    final spoken = tester.ensureSemantics();
    await open(tester, Routes.settings);
    tester.view.physicalSize = const Size(360, 3000);
    await tester.pumpAndSettle();
    expect(live(tester), isEmpty);
    await tap(tester, find.text(text.proRestore));
    expect(live(tester).single, startsWith('${text.proRestore}\n'));
    spoken.dispose();
  });

  testWidgets('the checks for every screen notice what is wrong', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final spoken = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: kitTheme(Brightness.light),
        home: Scaffold(
          body: Column(
            children: <Widget>[
              GestureDetector(
                onTap: () {},
                child: const SizedBox(width: 40, height: 40),
              ),
              const Text('faint', style: TextStyle(color: Color(0xFFAAAAAA))),
              const ExcludeSemantics(child: Text('silent')),
              Semantics(
                container: true,
                sortKey: const OrdinalSortKey(3),
                child: const Text('above'),
              ),
              Semantics(
                container: true,
                sortKey: const OrdinalSortKey(2),
                child: const Text('below'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final heard = hardToHear(tester).join('\n');
    expect(heard, contains('nothing is said'));
    expect(heard, contains('seen but never said: "silent"'));
    expect(heard, contains('"below" is read before "above"'));
    expect(heard, contains('there is no heading'));
    expect(heard, contains('does not say its name'));
    expect(hardToPress(tester), isNotEmpty);
    expect(await hardToSee(tester), <Matcher>[contains('"faint"')]);
    spoken.dispose();
  });
}
