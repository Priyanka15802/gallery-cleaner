// Track C, task C13, finding 2 in docs/input/random_use.md. Fails on main of
// 25 December 2026.

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  testWidgets('words take the new size when the phone\'s text size changes', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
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
    await tester.tap(find.widgetWithText(ShelfTile, text.shelfGoodMorning));
    await tester.pumpAndSettle();
    double height() => tester
        .renderObject<RenderParagraph>(find.text(text.reviewHint))
        .size
        .height;
    final before = height();

    // The person makes the letters larger in the phone's settings and comes
    // back to the app.
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    await tester.pumpAndSettle();

    expect(
      height(),
      greaterThan(before),
      reason: 'the hint under the title is still laid out at the old size',
    );
    await tester.tap(find.widgetWithText(KitButton, text.reviewUntickAll));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
