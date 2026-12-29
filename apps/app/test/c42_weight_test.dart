import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/phone_tired.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// C42 (4): cards with weight. One by one, an image springs back past its
/// place when let go early, and a decided one goes down into its button,
/// which gives. A pressed shelf sinks a little. None of it on a tired phone.
void main() {
  late AppText text;
  late List<Finding> items;

  Finder button(String label) => find.widgetWithText(KitButton, label);

  Future<void> press(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> frames(WidgetTester tester, int count) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  /// Up to the shelves.
  Future<PretendGallery> begin(
    WidgetTester tester, {
    required bool tired,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      PhoneTired.phone,
      (call) async => tired,
    );
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    text = await AppText.delegate.load(const Locale('en'));
    final phone = PretendGallery(count: 120, tick: Duration.zero);
    await tester.pumpWidget(
      GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
    );
    await tester.pumpAndSettle();
    await press(tester, button(text.welcomeButton));
    if (button(text.permissionButton).evaluate().isNotEmpty) {
      await press(tester, button(text.permissionButton));
    }
    return phone;
  }

  /// Into "Take a look", one by one.
  Future<void> start(WidgetTester tester, {required bool tired}) async {
    final phone = await begin(tester, tired: tired);
    await press(tester, find.widgetWithText(ShelfTile, text.shelfNotSure));
    items = await phone.findings(Shelf.notSure, limit: 500);
    await press(tester, button(text.swipeStart));
  }

  Finder image(int i) => find.byKey(ValueKey<String>(items[i].item.id));

  /// Where the image is drawn, from its place.
  Offset moved(WidgetTester tester, int i) {
    final shifts = tester.widgetList<Transform>(
      find.descendant(of: image(i), matching: find.byType(Transform)),
    );
    var at = Offset.zero;
    for (final shift in shifts) {
      final t = shift.transform.getTranslation();
      at += Offset(t.x, t.y);
    }
    return at;
  }

  for (final tired in <bool>[false, true]) {
    testWidgets(
      'let go early, it ${tired ? 'glides back as before' : 'springs back past its place'}',
      (tester) async {
        await start(tester, tired: tired);
        final hand = await tester.startGesture(tester.getCenter(image(0)));
        for (var i = 0; i < 8; i++) {
          await hand.moveBy(const Offset(-10, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(moved(tester, 0).dx, lessThan(-60));
        await hand.up();
        var past = 0.0;
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          if (moved(tester, 0).dx > past) past = moved(tester, 0).dx;
        }
        tired
            ? expect(past, lessThan(0.5))
            : expect(past, greaterThan(2), reason: 'a little past, then back');
        await tester.pumpAndSettle();
        expect(moved(tester, 0).dx, closeTo(0, 0.5));
        // Nothing waits for the spring: the next swipe is taken at once.
        expect(find.text(text.scanProgress('1', '${items.length}')), findsOne);
      },
    );
  }

  testWidgets('a decided image goes down into its button, which gives', (
    tester,
  ) async {
    await start(tester, tired: false);
    await tester.fling(image(0), const Offset(-60, 0), 1500);
    // The next image and the count are there at once.
    await tester.pump();
    expect(find.text(text.scanProgress('2', '${items.length}')), findsOne);
    var down = 0.0;
    var gave = false;
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (image(0).evaluate().isNotEmpty) {
        final dy = moved(tester, 0).dy;
        if (dy > down) down = dy;
      }
      for (final scale in tester.widgetList<Transform>(
        find.ancestor(
          of: button(text.swipeBin),
          matching: find.byType(Transform),
        ),
      )) {
        if (scale.transform.storage[0] < 0.99) gave = true;
      }
    }
    expect(down, greaterThan(100), reason: 'toward the Bin button below');
    expect(gave, isTrue);
    await tester.pumpAndSettle();
    expect(image(0), findsNothing);
  });

  for (final tired in <bool>[false, true]) {
    testWidgets(
      'a pressed shelf ${tired ? 'stays as before' : 'sinks a little'}',
      (tester) async {
        await begin(tester, tired: tired);
        final tile = find.widgetWithText(ShelfTile, text.shelfNotSure);
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        double smallest() => tester
            .widgetList<Transform>(
              find.descendant(of: tile, matching: find.byType(Transform)),
            )
            .map((t) => t.transform.storage[0])
            .fold(1, (a, b) => a < b ? a : b);
        final hand = await tester.startGesture(tester.getCenter(tile));
        await frames(tester, 12);
        tired ? expect(smallest(), 1) : expect(smallest(), lessThan(0.99));
        await hand.cancel();
        await tester.pumpAndSettle();
        expect(smallest(), closeTo(1, 0.001));
      },
    );
  }
}
