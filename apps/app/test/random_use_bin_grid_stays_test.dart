// Track C, task C23, finding 3 in docs/input/random_use2.md: with large
// text, the first tick in the bin changes the words of "Bring all back",
// and when they take another line every image moves down.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

void main() {
  setUpAll(loadFonts);

  for (final (code, size) in const <(String, Size)>[
    ('bn', Size(412, 915)),
    ('ta', Size(800, 1280)),
  ]) {
    testWidgets('a tick in the bin does not move the images: $code, '
        '${size.width.round()}x${size.height.round()}, text 2x', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final text = await AppText.delegate.load(Locale(code));
      await tester.pumpWidget(
        GalleryApp(
          engine: PretendGallery(
            count: 300,
            startAccess: PhotoAccess.full,
            tick: Duration.zero,
          ),
          store: FakeStore(),
          locale: Locale(code),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.welcomeButton));
      await tester.pumpAndSettle();

      // Good morning into the bin.
      final shelf = find.widgetWithText(ShelfTile, text.shelfGoodMorning);
      await tester.ensureVisible(shelf);
      await tester.pumpAndSettle();
      await tester.tap(shelf);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.reviewMove).first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(KitSheet),
          matching: find.widgetWithText(KitButton, text.reviewMove),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.backToShelves));
      await tester.pumpAndSettle();

      // The bin, with text twice as large.
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.binTitle).first);
      await tester.pumpAndSettle();
      final first = find.byType(ImageTile).first;
      // Not built yet while the words and buttons above fill the screen.
      while (find.byType(ImageTile).evaluate().isEmpty) {
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -200));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(first);
      await tester.pumpAndSettle();
      final before = tester.getRect(first);

      await tester.tap(first);
      await tester.pumpAndSettle();

      expect(
        tester.getRect(first),
        before,
        reason:
            '"${text.binRestoreAll}" became '
            '"${text.binRestoreSome(1, text.number(1))}", which takes '
            'another line above the images',
      );
    });
  }
}
