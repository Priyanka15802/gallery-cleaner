import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/app_scope.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:app/src/widgets/passing_pictures.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

const Duration tick = Duration(milliseconds: 100);

/// C42 (1) with B65: the person's own pictures pass into the lens from the
/// first seconds, small, blurred, unnamed and untappable, at most three at a
/// time, until the first shelf is there.
void main() {
  late AppText text;
  late PretendGallery phone;

  Future<void> search(WidgetTester tester, {required bool tired}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      (call) async => tired,
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: phone = PretendGallery(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: tick,
        ),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
  }

  Finder passing() => find.descendant(
    of: find.byType(PassingPictures),
    matching: find.byType(Image),
  );

  bool shelfThere(WidgetTester tester) =>
      AppScope.of(tester.element(find.byType(MaterialApp).first)).scan.shelves
          .any((s) => s.count > 0);

  testWidgets('pass by until the first shelf, small and unnamed', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await search(tester, tired: false);
    var seen = 0;
    var most = 0;
    var frames = 0;
    // Every frame for two seconds, then less often.
    while (!shelfThere(tester) && frames < 400) {
      await tester.pump(const Duration(milliseconds: 16));
      frames++;
      final now = passing().evaluate().length;
      if (now > 0) seen++;
      if (now > most) most = now;
      for (final e in passing().evaluate()) {
        final size = tester.getSize(find.byWidget(e.widget));
        expect(size.width, lessThanOrEqualTo(56));
      }
      if (now > 0) {
        expect(
          find.descendant(
            of: find.byType(PassingPictures),
            matching: find.byType(ImageFiltered),
          ),
          findsWidgets,
          reason: 'never sharp',
        );
        expect(
          find.descendant(
            of: find.byType(PassingPictures),
            matching: find.byType(IgnorePointer),
          ),
          findsWidgets,
        );
      }
    }
    expect(seen, greaterThan(0), reason: 'the person saw their pictures');
    expect(most, lessThanOrEqualTo(PassingPictures.most));
    expect(
      find.bySemanticsLabel(RegExp('passing', caseSensitive: false)),
      findsNothing,
    );
    // Once a shelf is there, none pass any more.
    for (var i = 0; i < 40; i++) {
      await tester.pump(tick);
      if (shelfThere(tester)) {
        expect(find.byType(PassingPictures), findsNothing);
      }
    }
    phone.rest = null;
    await tester.pump(const Duration(seconds: 20));
    handle.dispose();
  });

  testWidgets('stand still on a tired phone', (tester) async {
    await search(tester, tired: true);
    var most = 0;
    for (var i = 0; i < 20 && !shelfThere(tester); i++) {
      await tester.pump(tick);
      final now = passing().evaluate().length;
      if (now > most) most = now;
    }
    expect(most, lessThanOrEqualTo(PassingPictures.most));
    await tester.pump(const Duration(seconds: 20));
  });
}
