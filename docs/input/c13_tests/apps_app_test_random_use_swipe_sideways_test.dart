// Track C, task C13, finding 3 in docs/input/random_use.md. Fails on main of
// 25 December 2026.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('one by one fits a phone on its side with large text', (
    tester,
  ) async {
    // An Android phone turned on its side, with the app's largest text.
    tester.view
      ..physicalSize = const Size(740, 360)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final text = await AppText.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      GalleryApp(
        engine: PretendGallery(
          count: 300,
          startAccess: PhotoAccess.full,
          tick: Duration.zero,
        ),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(text.welcomeButton));
    await tester.pumpAndSettle();
    final shelf = find.widgetWithText(ShelfTile, text.shelfNotSure);
    await tester.scrollUntilVisible(
      shelf,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(shelf);
    await tester.pumpAndSettle();
    final start = find.widgetWithText(KitButton, text.swipeStart);
    await tester.scrollUntilVisible(
      start,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(start);
    await tester.pumpAndSettle();

    expect(
      tester.takeException(),
      isNull,
      reason: 'the image, its day and three buttons need more than 360 px',
    );
    final undo = tester.getRect(find.widgetWithText(KitButton, text.swipeUndo));
    expect(undo.bottom, lessThanOrEqualTo(360));
  });
}
