import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// Remembers what it was asked to keep and to move.
class WatchedPhone extends PretendGallery {
  WatchedPhone() : super(count: 120, tick: Duration.zero);

  final List<String> kept = <String>[];
  final List<String> moved = <String>[];
  bool broken = false;

  @override
  Future<void> keep(List<String> ids) async {
    if (broken) throw Exception('The phone does not answer');
    kept.addAll(ids);
    return super.keep(ids);
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) {
    moved.addAll(ids);
    return super.moveToBin(ids);
  }
}

late AppText text;
late List<Finding> items;

Finder button(String label) => find.widgetWithText(KitButton, label);

Future<void> press(WidgetTester tester, String label) async {
  await tester.ensureVisible(button(label).last);
  await tester.pumpAndSettle();
  await tester.tap(button(label).last);
  await tester.pumpAndSettle();
}

/// Starts the app and opens the first undecided image of "Take a look".
Future<WatchedPhone> start(WidgetTester tester, {bool calm = false}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (calm) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
  text = await AppText.delegate.load(const Locale('en'));
  final phone = WatchedPhone();
  await tester.pumpWidget(
    GalleryApp(engine: phone, store: FakeStore(), locale: const Locale('en')),
  );
  await tester.pumpAndSettle();
  await press(tester, text.welcomeButton);
  if (button(text.permissionButton).evaluate().isNotEmpty) {
    await press(tester, text.permissionButton);
  }
  await openShelf(tester);
  items = await phone.findings(Shelf.notSure, limit: 500);
  expect(items.length, greaterThan(3));
  await press(tester, text.swipeStart);
  return phone;
}

Future<void> openShelf(WidgetTester tester) async {
  final tile = find.widgetWithText(ShelfTile, text.shelfNotSure);
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Finder image(int i) => find.byKey(ValueKey<String>(items[i].item.id));

String place(int i) => text.scanProgress('${i + 1}', '${items.length}');

Future<void> swipe(WidgetTester tester, int i, double dx) async {
  await tester.drag(image(i), Offset(dx, 0));
  await tester.pumpAndSettle();
}

String picked(int count) => text.reviewPicked(count, text.number(count));

void main() {
  testWidgets('left is for the bin, right is kept, and nothing moves yet', (
    tester,
  ) async {
    final phone = await start(tester);
    expect(find.text(place(0)), findsOneWidget);
    await swipe(tester, 0, -200);
    expect(find.text(place(1)), findsOneWidget);
    await swipe(tester, 1, 200);
    expect(find.text(place(2)), findsOneWidget);
    expect(phone.kept, isEmpty);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(phone.kept, <String>[items[1].item.id]);
    expect(phone.moved, isEmpty);
    expect(find.text(picked(1)), findsOneWidget);

    // Going on starts where the person stopped.
    await press(tester, text.swipeStart);
    expect(
      find.text(text.scanProgress('1', '${items.length - 2}')),
      findsOneWidget,
    );
    expect(image(2), findsOneWidget);
  });

  testWidgets('a short pull changes nothing, a quick flick decides', (
    tester,
  ) async {
    await start(tester);
    await swipe(tester, 0, -60);
    expect(find.text(place(0)), findsOneWidget);
    expect(tester.getCenter(image(0)).dx, closeTo(180, 1));

    // Pulled far, then flicked back.
    final hand = await tester.startGesture(tester.getCenter(image(0)));
    var time = Duration.zero;
    Future<void> go(double dx) async {
      time += const Duration(milliseconds: 10);
      await hand.moveBy(Offset(dx, 0), timeStamp: time);
      await tester.pump(const Duration(milliseconds: 10));
    }

    for (var i = 0; i < 20; i++) {
      await go(-10);
    }
    for (var i = 0; i < 5; i++) {
      await go(15);
    }
    await hand.up(timeStamp: time);
    await tester.pumpAndSettle();
    expect(find.text(place(0)), findsOneWidget);

    await tester.fling(image(0), const Offset(-60, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text(place(1)), findsOneWidget);
  });

  for (final calm in <bool>[false, true]) {
    testWidgets('the buttons do the same, with undo, less movement: $calm', (
      tester,
    ) async {
      final phone = await start(tester, calm: calm);
      expect(
        tester.widget<KitButton>(button(text.swipeUndo)).onPressed,
        isNull,
      );
      await press(tester, text.swipeBin);
      await press(tester, text.swipeKeep);
      expect(find.text(place(2)), findsOneWidget);
      await press(tester, text.swipeUndo);
      expect(find.text(place(1)), findsOneWidget);
      expect(tester.getCenter(image(1)).dx, closeTo(180, 1));
      await press(tester, text.swipeUndo);
      expect(find.text(place(0)), findsOneWidget);
      await press(tester, text.swipeKeep);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.text(picked(0)), findsOneWidget);
      expect(phone.kept, <String>[items[0].item.id]);
    });
  }

  testWidgets('fast taps do not wait for the movement', (tester) async {
    await start(tester);
    await tester.tap(button(text.swipeBin));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(button(text.swipeKeep));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(button(text.swipeUndo));
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(button(text.swipeBin));
    await tester.pumpAndSettle();
    expect(find.text(place(2)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after the last image the ticked ones can be moved', (
    tester,
  ) async {
    final phone = await start(tester);
    await press(tester, text.swipeBin);
    await press(tester, text.swipeBin);
    for (var i = 2; i < items.length; i++) {
      await press(tester, text.swipeKeep);
    }
    final kept = items.length - 2;
    expect(find.text(text.swipeOver), findsOneWidget);
    expect(find.text(text.swipeKept(kept, '$kept')), findsOneWidget);

    // Even the last one can be undone.
    await press(tester, text.swipeUndo);
    expect(find.text(place(items.length - 1)), findsOneWidget);
    await press(tester, text.swipeKeep);

    await pressMove(tester, text);
    expect(find.text(text.confirmTitle(2, '2')), findsOneWidget);
    expect(phone.moved, isEmpty);
    await pressMove(tester, text);
    expect(phone.moved, <String>[items[0].item.id, items[1].item.id]);
    expect(phone.kept, hasLength(kept));
    expect(find.text(text.doneTitle), findsOneWidget);
  });

  testWidgets('with everything kept there is nothing to move', (tester) async {
    await start(tester);
    for (var i = 0; i < items.length; i++) {
      await press(tester, text.swipeKeep);
    }
    expect(moveButton(text), findsNothing);
    await press(tester, text.swipeSeeAll);
    expect(button(text.swipeStart), findsNothing);
  });

  testWidgets('a phone that cannot note it asks again next time', (
    tester,
  ) async {
    final phone = await start(tester);
    phone.broken = true;
    await press(tester, text.swipeKeep);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await press(tester, text.swipeStart);
    expect(find.text(place(0)), findsOneWidget);
  });

  testWidgets('says why an image is here', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip(text.whyHere));
    await tester.pumpAndSettle();
    expect(find.textContaining(text.whyNotSure), findsOneWidget);
  });

  testWidgets('a screen reader hears each image and can choose', (
    tester,
  ) async {
    final spoken = tester.ensureSemantics();
    await start(tester);
    String heard(int i) =>
        '${place(i)}. ${text.spoken(items[i].item)}, '
        '${text.size(items[i].item.bytes)}';
    expect(
      tester.getSemantics(find.bySemanticsLabel(heard(0))),
      isSemantics(isLiveRegion: true),
    );
    tester.semantics.tap(find.semantics.byLabel(text.swipeBin));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(heard(1)), findsOneWidget);
    // Only the current image, not the one waiting behind it.
    expect(find.bySemanticsLabel(RegExp('^Image from')), findsOneWidget);
    spoken.dispose();
  });

  testWidgets('only "Take a look" goes one by one', (tester) async {
    await start(tester);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(ShelfTile, text.shelfGoodMorning);
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(button(text.swipeStart), findsNothing);
  });
}
