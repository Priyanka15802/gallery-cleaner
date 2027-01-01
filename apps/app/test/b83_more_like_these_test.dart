import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/app_scope.dart';
import 'package:app/src/routes.dart';
import 'package:app/src/screens/done_screen.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/screens/shelves_screen.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/kept_photo_card.dart';
import 'package:app/src/widgets/more_like_these_line.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/look_phone.dart';
import 'support/move.dart';
import 'support/visit.dart';

/// B83: whoever has cleared a shelf and still sees such cards in the gallery
/// learns that they wait on Take a look.
void main() {
  late AppText text;
  setUpAll(() async {
    await loadFonts();
    text = await AppText.delegate.load(const Locale('en'));
  });

  List<Finding> some(
    int count,
    Reason reason, {
    int from = 0,
    int confidence = 75,
  }) => <Finding>[
    for (var i = 0; i < count; i++)
      onTakeALook(from + i, confidence, <Reason>[reason]),
  ];

  /// The app on its shelves, after a search.
  Future<NavigatorState> start(WidgetTester tester, LookPhone phone) async {
    tester.view
      ..physicalSize = const Size(400, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final notes = MemoryNotes();
    await notes.write('pro_card_shown', 'yes');
    await tester.pumpWidget(
      GalleryApp(
        key: UniqueKey(),
        engine: phone,
        store: FakeStore(),
        notes: notes,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
    await tester.pumpAndSettle();
    return tester.state<NavigatorState>(find.byType(Navigator));
  }

  Future<void> open(WidgetTester tester, String route, Object to) async {
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .pushNamed(route, arguments: to)
        .ignore();
    await tester.pumpAndSettle();
  }

  const moved = BinResult(
    changedIds: <String>['moved'],
    failedIds: <String>[],
    bytes: 1000,
  );

  Finder line(String words) => find.widgetWithText(KitButton, words);
  final anyLine = find.descendant(
    of: find.byType(MoreLikeTheseLine),
    matching: find.byType(KitButton),
  );

  testWidgets('the line says the number over the group, and only where enough '
      'wait', (tester) async {
    for (final (shelf, reason, least, words)
        in <(Shelf, Reason, int, String Function(String))>[
          (Shelf.festivals, Reason.festivalText, 3, text.moreFestivals),
          (Shelf.goodMorning, Reason.greetingText, 10, text.moreGoodMornings),
          (Shelf.quotes, Reason.quoteText, 10, text.moreQuotes),
        ]) {
      for (final count in <int>[0, least - 1, least, 118]) {
        // Others there never count, nor does one with a person on it.
        final phone = LookPhone(<Finding>[
          ...some(count, reason),
          ...some(20, Reason.designedCard, from: 500),
          ...some(20, reason, from: 600, confidence: 50),
        ]);
        final navigator = await start(tester, phone);
        for (final (route, to) in <(String, Object)>[
          (Routes.review, shelf),
          (Routes.done, Moved(moved, from: shelf)),
        ]) {
          await open(tester, route, to);
          final reason = '$count, $route, $shelf';
          expect(
            anyLine,
            count < least ? findsNothing : findsOneWidget,
            reason: reason,
          );
          if (count >= least) {
            expect(line(words('$count')), findsOneWidget, reason: reason);
          }
          // One quiet thing on Done, not two.
          expect(
            line(text.shareOffer),
            route == Routes.done && count < least
                ? findsOneWidget
                : findsNothing,
            reason: reason,
          );
          navigator.pop();
          await tester.pumpAndSettle();
        }
        await open(tester, Routes.review, Shelf.notSure);
        if (count >= least) {
          expect(
            find.textContaining(text.scanFound(count, '$count', '')),
            findsOneWidget,
          );
        }
      }
    }
  });

  testWidgets('no line on other shelves, nor while the rest is still ticked', (
    tester,
  ) async {
    await start(tester, LookPhone(some(50, Reason.festivalText)));
    for (final to in <Object>[
      const Moved(moved, from: Shelf.copies),
      const Moved(moved, from: Shelf.notSure),
      const Moved(moved, from: Shelf.festivals, more: true),
      const Moved(moved, videos: true),
      moved,
    ]) {
      await open(tester, Routes.done, to);
      expect(anyLine, findsNothing);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
    await open(tester, Routes.review, Shelf.notSure);
    expect(anyLine, findsNothing);
    expect(line(text.moreFestivals('50')), findsNothing);
  });

  testWidgets('an own photo waits for a clean without the line', (
    tester,
  ) async {
    for (final count in <int>[30, 0]) {
      await start(tester, LookPhone(some(count, Reason.festivalText)));
      final context = tester.element(find.byType(ShelvesScreen));
      await AppScope.of(context).keptPhoto.prepare();
      await open(
        tester,
        Routes.done,
        const Moved(moved, from: Shelf.festivals),
      );
      expect(anyLine, count > 0 ? findsOneWidget : findsNothing);
      expect(
        find.byType(KeptPhotoCard),
        count > 0 ? findsNothing : findsOneWidget,
      );
    }
  });

  testWidgets('it follows when the careful look moves an image, and goes with '
      'the last', (tester) async {
    final phone = LookPhone(some(12, Reason.festivalText))..looked.value = 0;
    await start(tester, phone);
    await open(tester, Routes.review, Shelf.festivals);
    expect(line(text.moreFestivals('12')), findsOneWidget);

    Future<void> findSomebody(int count) async {
      phone.images = <Finding>[
        ...some(count, Reason.festivalText, confidence: 50),
        ...some(12 - count, Reason.festivalText, from: count),
      ];
      phone.looked.value = count;
      await tester.pumpAndSettle();
    }

    await findSomebody(5);
    expect(line(text.moreFestivals('7')), findsOneWidget);
    final height = tester.getSize(anyLine);
    await findSomebody(12);
    // It keeps its room, but nobody can see or press it.
    final Visibility(:visible) = tester.widget(
      find.descendant(
        of: find.byType(MoreLikeTheseLine),
        matching: find.byType(Visibility),
      ),
    );
    expect(visible, isFalse);
    expect(tester.getSize(anyLine).height, height.height);
  });

  testWidgets('from the end of a shelf to just that group, and back', (
    tester,
  ) async {
    final phone = LookPhone(<Finding>[
      ...some(30, Reason.festivalText),
      ...some(20, Reason.greetingText, from: 500),
    ]);
    final navigator = await start(tester, phone);
    await open(tester, Routes.review, Shelf.festivals);
    final ticked = find.byWidgetPredicate((w) => w is ImageTile && w.ticked);
    final before = ticked.evaluate().length;
    expect(before, greaterThan(0));
    await tester.tap(line(text.moreFestivals('30')));
    await tester.pumpAndSettle();
    expect(find.text(text.shelfNotSure), findsOneWidget);
    expect(find.text(text.reviewWishes), findsOneWidget);
    expect(find.text(text.shelfGoodMorning), findsNothing);
    expect(find.byType(ImageTile), findsNWidgets(30));
    // Nothing is ticked before the group's own button is pressed.
    expect(ticked, findsNothing);
    await tester.tap(line(text.screenshotsTickYear));
    await tester.pumpAndSettle();
    expect(ticked, findsNWidgets(30));

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text(text.shelfFestivals), findsOneWidget);
    expect(ticked, findsNWidgets(before));
    expect(line(text.moreFestivals('30')), findsOneWidget);
  });

  testWidgets('Done after that group leads to all shelves, which know of it', (
    tester,
  ) async {
    final phone = _MovingPhone(some(30, Reason.festivalText));
    final navigator = await start(tester, phone);
    await open(tester, Routes.review, Shelf.festivals);
    await tester.tap(line(text.moreFestivals('30')));
    await tester.pumpAndSettle();
    await tester.tap(line(text.screenshotsTickYear));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text));
    await tester.pumpAndSettle();
    await tester.tap(moveButton(text).last);
    await tester.pumpAndSettle();
    expect(find.text(text.doneTitle), findsOneWidget);
    final scan = AppScope.of(navigator.context).scan;
    expect(scan.shelves.where((s) => s.shelf == Shelf.notSure), isEmpty);
    await tester.tap(line(text.backToShelves));
    await tester.pumpAndSettle();
    expect(find.byType(ShelvesScreen), findsOneWidget);
  });

  testWidgets('from Done to the group, and back to all shelves', (
    tester,
  ) async {
    final navigator = await start(
      tester,
      LookPhone(some(30, Reason.festivalText)),
    );
    await open(tester, Routes.done, const Moved(moved, from: Shelf.festivals));
    await tester.tap(line(text.moreFestivals('30')));
    await tester.pumpAndSettle();
    final ReviewScreen(:only, :shelf) = tester.widget(
      find.byType(ReviewScreen),
    );
    expect((only, shelf), (LookGroup.wishes, Shelf.notSure));
    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.byType(DoneScreen), findsNothing);
    expect(find.byType(ShelvesScreen), findsOneWidget);
  });
}

/// Also forgets what was moved from Take a look.
class _MovingPhone extends LookPhone {
  _MovingPhone(super.images);

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    images = <Finding>[
      for (final f in images)
        if (!ids.contains(f.item.id)) f,
    ];
    return BinResult(
      changedIds: ids,
      failedIds: const <String>[],
      bytes: 1000 * ids.length,
    );
  }

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    for (final s in await super.shelves())
      if (s.shelf != Shelf.notSure) s,
    if (images.isNotEmpty)
      ShelfSummary(
        shelf: Shelf.notSure,
        count: images.length,
        bytes: 1000 * images.length,
        tickedCount: 0,
        tickedBytes: 0,
        coverIds: const <String>[],
      ),
  ];
}
