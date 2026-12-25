// Track C, task C13, finding 1 in docs/input/random_use.md. Fails on main of
// 25 December 2026.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('a tick does not move the images under the finger', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text = await AppText.delegate.load(const Locale('en'));
    final phone = PretendGallery(
      count: 300,
      startAccess: PhotoAccess.full,
      tick: Duration.zero,
    );
    await tester.pumpWidget(
      GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();

    // Devotional: nothing is ticked there until the person taps.
    final shelf = find.widgetWithText(ShelfTile, text.shelfDevotional);
    await tester.ensureVisible(shelf);
    await tester.pumpAndSettle();
    await tester.tap(shelf);
    await tester.pumpAndSettle();
    final ids = <String>[
      for (final f in await phone.findings(Shelf.devotional)) f.item.id,
    ];
    Finder tile(String id) => find.descendant(
      of: find.byKey(ValueKey<String>(id)),
      matching: find.byType(ImageTile),
    );
    // The first image and the one below it, both in sight.
    await tester.ensureVisible(tile(ids[0]));
    await tester.pumpAndSettle();
    expect(tile(ids[3]).hitTestable(), findsOneWidget);
    final below = tester.getRect(tile(ids[3]));

    await tester.tap(tile(ids[0]));
    await tester.pumpAndSettle();

    expect(
      tester.getRect(tile(ids[3])),
      below,
      reason:
          'the first tick brings "Untick all" above the grid, which pushes '
          'every image down',
    );

    // So a quick second tap on the image below ticks another one.
    await tester.tapAt(below.center);
    await tester.pumpAndSettle();
    expect(tester.widget<ImageTile>(tile(ids[3])).ticked, isTrue);
  });
}
