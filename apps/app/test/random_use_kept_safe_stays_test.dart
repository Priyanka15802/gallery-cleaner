// Track C, task C23, finding 2 in docs/input/random_use2.md: while the
// search runs, a shelf that comes back goes in before "Kept safe", which is
// always last, so "Kept safe" moves under the finger.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/visit.dart';

void main() {
  setUpAll(loadFonts);

  for (final size in const <Size>[Size(360, 740), Size(1280, 800)]) {
    testWidgets('Kept safe keeps its place while the search runs: '
        '${size.width.round()}x${size.height.round()}', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final text = await AppText.delegate.load(const Locale('en'));
      final phone = PretendGallery(
        count: 600,
        startAccess: PhotoAccess.full,
        tick: const Duration(seconds: 3),
      );
      await tester.pumpWidget(
        GalleryApp(
          engine: phone,
          store: FakeStore(),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(text.welcomeButton));
      final kept = find.byKey(const ValueKey<Shelf>(Shelf.protected));
      final morning = find.byKey(const ValueKey<Shelf>(Shelf.goodMorning));
      while (kept.evaluate().isEmpty) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();

      // Stop the search, and move every good morning image found so far.
      await tester.tap(find.widgetWithText(KitButton, text.scanStop));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      await tester.ensureVisible(morning);
      await tester.pumpAndSettle();
      await tester.tap(morning);
      await tester.pumpAndSettle();
      for (final tile in find.byType(ImageTile).evaluate().toList()) {
        if (tile.widget case ImageTile(ticked: false)) {
          final at = find.byWidget(tile.widget);
          await tester.ensureVisible(at);
          await tester.pumpAndSettle();
          await tester.tap(at);
          await tester.pumpAndSettle();
        }
      }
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
      expect(morning, findsNothing, reason: 'Good morning was not emptied');

      // The search goes on. The person only watches.
      final going = find.widgetWithText(KitButton, text.scanContinue);
      await tester.ensureVisible(going);
      await tester.pumpAndSettle();
      await tester.tap(going);
      await tester.pump();
      final before = tester.getRect(kept);
      for (var second = 1; second <= 200; second++) {
        await tester.pump(const Duration(seconds: 1));
        if (find.text(text.scanStop).evaluate().isEmpty) break;
        expect(
          tester.getRect(kept),
          before,
          reason:
              'after $second s, Kept safe moved'
              '${morning.evaluate().isEmpty ? '' : ': Good morning came back '
                        'and went in before it'}',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
