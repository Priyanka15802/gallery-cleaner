import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:app/src/widgets/gallery_drawing.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// C42 (2): after the phone's yes, the moved images fly into the lens, and
/// Done is there at once with its words and buttons. On a tired phone Done
/// comes as before.
void main() {
  late AppText text;

  Finder button(String label) => find.widgetWithText(KitButton, label);

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> toTheQuestion(WidgetTester tester, {required bool tired}) async {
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
        engine: PretendGallery(count: 120, tick: Duration.zero),
        store: FakeStore(),
        locale: const Locale('en'),
      ),
    );
    await tester.pumpAndSettle();
    await press(tester, button(text.welcomeButton));
    if (button(text.permissionButton).evaluate().isNotEmpty) {
      await press(tester, button(text.permissionButton));
    }
    await press(
      tester,
      find.widgetWithText(ShelfTile, text.shelf(Shelf.goodMorning)),
    );
    await press(tester, moveButton(text).last);
    await tester.tap(moveButton(text).last);
  }

  testWidgets('the moved images fly into the lens, behind Done', (
    tester,
  ) async {
    await toTheQuestion(tester, tired: false);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // Done is there at once, with its words and its buttons.
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(button(text.backToShelves), findsOneWidget);
    expect(find.byType(KitLensFlight), findsOneWidget);
    expect(find.byType(PhotosStayDrawing), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(KitLens), findsOneWidget);
    // Behind every word: the flight comes first in its stack.
    final stack = tester.widget<Stack>(
      find
          .ancestor(
            of: find.byType(KitLensFlight),
            matching: find.byType(Stack),
          )
          .first,
    );
    expect(stack.children.first, isA<Positioned>());
    // Over in under a second, and the picture of Done plays.
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(KitLensFlight), findsNothing);
    expect(find.byType(PhotosStayDrawing), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('with Reduce Motion on an iPhone nothing flies', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(reduceMotion: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await toTheQuestion(tester, tired: false);
    await tester.pump();
    await tester.pump();
    expect(find.byType(KitLensFlight), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(find.byType(KitLensFlight), findsNothing);
  });

  testWidgets('a tired phone sees Done as before', (tester) async {
    await toTheQuestion(tester, tired: true);
    await tester.pumpAndSettle();
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(find.byType(KitLensFlight), findsNothing);
    expect(find.byType(PhotosStayDrawing), findsOneWidget);
  });
}
