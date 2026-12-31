import 'package:app/l10n/app_text.dart';
import 'package:app/src/state/one_move.dart';
import 'package:app/src/app.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/state/bin_log.dart';
import 'package:app/src/state/phone_notes.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/widgets/thumbnail.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

const Locale english = Locale('en');
const Locale hindi = Locale('hi');
const Locale marathi = Locale('mr');

/// A pretend phone on which things can go wrong.
class Phone extends PretendGallery {
  Phone({super.count = 300})
    : super(tick: Duration.zero, startAccess: PhotoAccess.full);

  /// Ids the phone refuses to move, bring back or delete.
  Set<String> stuck = <String>{};
  bool broken = false;

  /// Only the move fails, so the app cannot know whether anything moved.
  bool moveFails = false;

  /// The phone's question stays open after the app stopped hearing from it.
  bool silent = false;
  List<String> _openQuestion = const <String>[];

  /// The person presses Allow in the question that is still open.
  Future<void> allowLater() => super.moveToBin(_openQuestion);

  void _check() {
    if (broken) throw Exception('The phone does not answer');
  }

  BinResult _with(BinResult result, Set<String> refused) => BinResult(
    changedIds: result.changedIds,
    failedIds: <String>[...result.failedIds, ...refused],
    bytes: result.bytes,
    cancelledByPerson: result.cancelledByPerson,
  );

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async {
    _check();
    return super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    );
  }

  @override
  Future<BinResult> moveToBin(List<String> ids) async {
    _check();
    if (moveFails) throw Exception('The phone does not answer');
    if (silent) {
      _openQuestion = ids;
      return BinResult(changedIds: const <String>[], failedIds: ids, bytes: 0);
    }
    final refused = ids.toSet().intersection(stuck);
    final rest = ids.where((id) => !refused.contains(id)).toList();
    return _with(await super.moveToBin(rest), refused);
  }

  @override
  Future<BinResult> restoreFromBin(List<String> ids) async {
    _check();
    final refused = ids.toSet().intersection(stuck);
    final rest = ids.where((id) => !refused.contains(id)).toList();
    return _with(await super.restoreFromBin(rest), refused);
  }

  @override
  Future<BinResult> emptyBin() async {
    _check();
    return super.emptyBin();
  }

  @override
  Future<BinState> binState() async {
    _check();
    return super.binState();
  }
}

late AppText text;

/// Starts the app and goes to the shelves. With Pro, unless [store] says
/// otherwise, so that one move takes everything (B77 has a test of its own).
Future<void> start(
  WidgetTester tester,
  Phone phone, {
  Locale locale = english,
  PhoneNotes? notes,
  StoreApi? store,
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = const Size(360, 740)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  text = await AppText.delegate.load(locale);
  await tester.pumpWidget(
    GalleryApp(
      key: UniqueKey(),
      engine: phone,
      store: store ?? FakeStore(start: ProStatus.pro),
      notes: notes,
      locale: locale,
    ),
  );
  await tester.pumpAndSettle();
  await press(tester, text.welcomeButton);
}

Finder button(String label) => find.widgetWithText(KitButton, label);

Future<void> press(WidgetTester tester, String label) async {
  if (button(label).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      button(label),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(button(label).last);
  await tester.pumpAndSettle();
  await tester.tap(button(label).last);
  await tester.pumpAndSettle();
}

Future<void> openShelf(WidgetTester tester, Shelf shelf) async {
  final tile = find.widgetWithText(ShelfTile, text.shelf(shelf));
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

Future<void> move(WidgetTester tester) async {
  await pressMove(tester, text);
  await pressMove(tester, text);
}

/// Large text can push the first images below the lower edge.
Future<void> toImages(WidgetTester tester) async {
  while (find.byType(ImageTile).hitTestable().evaluate().isEmpty) {
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
    await tester.pumpAndSettle();
  }
}

Future<void> openBin(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(TextButton, text.binTitle));
  await tester.pumpAndSettle();
}

String picked(int count) => text.reviewPicked(count, text.number(count));

/// Every word on the screen, and every word a screen reader would say.
String allWords(WidgetTester tester) => <String>[
  for (final widget in tester.widgetList<RichText>(
    find.byType(RichText, skipOffstage: false),
  ))
    widget.text.toPlainText(),
].join('\n');

/// Any claim that space is already free.
final RegExp freed = RegExp(
  r'\bfreed\b|\b(is|are|now) free\b|जगह (बन गई|ख़ाली हुई|ख़ाली हो गई)|मोकळी झाली',
  caseSensitive: false,
);

final TargetPlatformVariant bothPhones = TargetPlatformVariant(<TargetPlatform>{
  TargetPlatform.android,
  TargetPlatform.iOS,
});

void main() {
  group('nothing says "freed" before the bin is emptied', () {
    for (final locale in <Locale>[english, hindi, marathi]) {
      testWidgets(locale.languageCode, (tester) async {
        final phone = Phone();
        await start(tester, phone, locale: locale);
        // The pattern does find the claim itself.
        expect(freed.hasMatch(text.binFreed('1 MB')), isTrue);
        expect(freed.hasMatch(text.binPartlyFreed('1 MB')), isTrue);

        void check() => expect(freed.stringMatch(allWords(tester)), isNull);
        check();
        await openShelf(tester, Shelf.goodMorning);
        check();
        await pressMove(tester, text);
        expect(find.text(text.cancel), findsOneWidget);
        check();
        await pressMove(tester, text);
        final bin = await phone.binState();
        expect(bin.count, greaterThan(0));
        final holds = text.binHolds(
          bin.count,
          text.number(bin.count),
          text.size(bin.bytes),
        );
        expect(find.text(holds), findsOneWidget);
        check();
        // Not on Done, and not on an iPhone, where Photos shows them.
        expect(find.text(text.binOnlyHere), findsNothing);
        await press(tester, text.backToShelves);
        await openBin(tester);
        expect(find.text(holds), findsOneWidget);
        expect(
          find.text(text.binOnlyHere),
          bin.canRestoreInApp ? findsOneWidget : findsNothing,
        );
        check();

        if (!bin.canEmptyInApp) return;
        phone.personSaysNo = true;
        await press(tester, text.binEmptyNow);
        check();
        phone.personSaysNo = false;
        await press(tester, text.binEmptyNow);
        expect(find.text(text.binFreed(text.size(bin.bytes))), findsOneWidget);
      }, variant: bothPhones);
    }
  });

  group('starts unticked:', () {
    test('devotional, unsure, kept safe and guarded images', () async {
      final phone = Phone(count: 1200);
      await phone.scan().drain<void>();
      final morning = await phone.findings(Shelf.goodMorning, limit: 5);
      final guarded = <String>[for (final f in morning) f.item.id];
      await phone.keep(guarded);
      for (final shelf in Shelf.values) {
        final review = ReviewController(phone, shelf);
        await review.load();
        final items = <Finding>[for (final g in review.groups) ...g.items];
        expect(items, isNotEmpty);
        final ticked = items.where((f) => review.isTicked(f.item.id)).toList();
        expect(
          ticked.where((f) => f.guards.isNotEmpty || f.isBestCopy),
          isEmpty,
        );
        if (shelf == Shelf.devotional ||
            shelf == Shelf.notSure ||
            shelf == Shelf.protected) {
          expect(ticked, isEmpty);
          // The button for all ticks does not go round the rule.
          review.tickPicks(review.groups.single);
          expect(review.tickedCount, 0);
        } else {
          expect(ticked, isNotEmpty);
        }
        if (shelf == Shelf.goodMorning) {
          expect(guarded.any(review.isTicked), isFalse);
          final before = review.tickedCount;
          review.untickAll(review.groups.single);
          expect(review.tickedCount, 0);
          expect(review.tickedBytes, 0);
          review.tickPicks(review.groups.single);
          expect(review.tickedCount, before);
          expect(guarded.any(review.isTicked), isFalse);
        }
        expect(
          review.tickedBytes,
          items
              .where((f) => review.isTicked(f.item.id))
              .fold<int>(0, (sum, f) => sum + f.item.bytes),
        );
        review.dispose();
      }
    });

    testWidgets('on the screen too', (tester) async {
      await start(tester, Phone());
      for (final shelf in <Shelf>[Shelf.devotional, Shelf.notSure]) {
        await openShelf(tester, shelf);
        expect(find.text(picked(0)), findsOneWidget);
        expect(find.text(text.reviewTickPicks), findsNothing);
        expect(tester.widget<KitButton>(moveButton(text)).onPressed, isNull);
        for (final tile in tester.widgetList<ImageTile>(
          find.byType(ImageTile),
        )) {
          expect(tile.ticked, isFalse);
        }
        await tester.pageBack();
        await tester.pumpAndSettle();
      }
      await openShelf(tester, Shelf.protected);
      expect(find.byType(ImageTile), findsWidgets);
      expect(moveButton(text), findsNothing);
      await tester.tap(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      expect(find.text(text.whyHere), findsOneWidget);
      expect(find.text(text.reviewTickOne), findsNothing);
    });
  });

  testWidgets('10,000 images: only what is on the screen is built and read', (
    tester,
  ) async {
    final phone = _ManyImages();
    await start(tester, phone);
    phone.asked.clear();
    await openShelf(tester, Shelf.goodMorning);
    expect(find.text(picked(10000)), findsOneWidget);
    expect(tester.widgetList(find.byType(ImageTile)).length, lessThan(60));
    expect(phone.asked.length, lessThan(60));

    // A tap keeps every tile and changes only its own.
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(picked(9999)), findsOneWidget);

    // A long, very fast scroll does not read everything it passes.
    phone.asked.clear();
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -600),
      20000,
    );
    await tester.pumpAndSettle();
    final passed = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .pixels;
    expect(passed, greaterThan(5000));
    final rows = passed / 120;
    expect(phone.asked.length, lessThan(rows * 3 / 2));
    // What is on the screen at the end is read.
    for (final tile in tester.widgetList<Thumbnail>(find.byType(Thumbnail))) {
      expect(phone.asked, contains(tile.id));
    }
  });

  testWidgets('the bar follows each tap with count and size', (tester) async {
    final phone = Phone();
    await start(tester, phone);
    await openShelf(tester, Shelf.goodMorning);
    final items = await phone.findings(Shelf.goodMorning, limit: 500);
    final bytes = items.fold(0, (sum, f) => sum + f.item.bytes);
    expect(find.text(picked(items.length)), findsOneWidget);
    expect(find.text(text.size(bytes)), findsOneWidget);
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(picked(items.length - 1)), findsOneWidget);
    expect(
      find.text(text.size(bytes - items.first.item.bytes)),
      findsOneWidget,
    );

    await press(tester, text.reviewUntickAll);
    expect(find.text(picked(0)), findsOneWidget);
    await press(tester, text.reviewTickPicks);
    expect(find.text(picked(items.length)), findsOneWidget);

    await pressMove(tester, text);
    expect(
      find.text(text.confirmTitle(items.length, text.number(items.length))),
      findsOneWidget,
    );
    expect(find.text(text.confirmBody(items.length)), findsOneWidget);
    expect(find.text(text.confirmSize(text.size(bytes))), findsOneWidget);
    await press(tester, text.cancel);
    expect((await phone.binState()).count, 0);
  });

  testWidgets('only an iPhone speaks of shared libraries before a move', (
    tester,
  ) async {
    await start(tester, Phone());
    await openShelf(tester, Shelf.goodMorning);
    await pressMove(tester, text);
    final isIphone = defaultTargetPlatform == TargetPlatform.iOS;
    expect(
      find.textContaining(text.confirmShared),
      isIphone ? findsOneWidget : findsNothing,
    );
  }, variant: bothPhones);

  testWidgets('holding shows the image large, the reasons and its tick', (
    tester,
  ) async {
    await start(tester, Phone());
    await openShelf(tester, Shelf.goodMorning);
    final before = tester.widget<ImageTile>(find.byType(ImageTile).first);
    expect(before.ticked, isTrue);
    await tester.longPress(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    expect(find.text(text.whyHere), findsOneWidget);
    for (final reason in <String>[
      text.reasonReceivedOnChat,
      text.reasonGreetingText,
    ]) {
      await tester.scrollUntilVisible(
        find.text(reason),
        50,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await press(tester, text.reviewUntickOne);
    expect(find.text(text.reviewTickOne), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    final after = tester.widget<ImageTile>(find.byType(ImageTile).first);
    expect(after.ticked, isFalse);
  });

  testWidgets('"Always keep" holds when a ticked shelf opens again', (
    tester,
  ) async {
    final phone = Phone();
    await start(tester, phone);
    await openShelf(tester, Shelf.goodMorning);
    final items = await phone.findings(Shelf.goodMorning, limit: 500);
    final id = items.first.item.id;
    ImageTile tile() => tester.widget<ImageTile>(find.byType(ImageTile).first);
    Future<bool> isKept() async {
      final now = await phone.findings(Shelf.goodMorning, limit: 500);
      return now
          .firstWhere((f) => f.item.id == id)
          .guards
          .contains(Guard.keptByUser);
    }

    Future<void> enlarge() async {
      await tester.longPress(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
    }

    // Taken back in time.
    await enlarge();
    final button = find.widgetWithText(KitButton, text.reviewKeep);
    final place = tester.getCenter(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text(text.guardKeptByUser), findsOneWidget);
    // A quick second tap in the same place changes nothing.
    await tester.tapAt(place);
    await tester.pumpAndSettle();
    expect(find.text(text.guardKeptByUser), findsOneWidget);
    await press(tester, text.swipeUndo);
    expect(find.text(text.guardKeptByUser), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(await isKept(), isFalse);
    expect(tile().ticked, isTrue);

    // For good.
    await enlarge();
    await press(tester, text.reviewKeep);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(await isKept(), isTrue);
    expect(tile().ticked, isFalse);
    expect(find.text(picked(items.length - 1)), findsOneWidget);
    await enlarge();
    expect(find.text(text.reviewKeep), findsNothing);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    await openShelf(tester, Shelf.goodMorning);
    expect(tile().ticked, isFalse);
    expect(find.text(picked(items.length - 1)), findsOneWidget);
    // Nor does "Tick our picks" take it.
    await press(tester, text.reviewUntickAll);
    await press(tester, text.reviewTickPicks);
    expect(tile().ticked, isFalse);
  });

  testWidgets('"Always keep" spares one copy and leaves the others ticked', (
    tester,
  ) async {
    final phone = Phone();
    await start(tester, phone);
    await openShelf(tester, Shelf.copies);
    List<ImageTile> tiles() =>
        tester.widgetList<ImageTile>(find.byType(ImageTile)).toList();
    final before = <bool>[for (final tile in tiles()) tile.ticked];
    final extra = before.indexOf(true);
    final stays = before.indexOf(false);

    // The one that stays has the button too.
    await tester.longPress(find.byType(ImageTile).at(stays));
    await tester.pumpAndSettle();
    expect(find.text(text.reviewKeep), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();

    await tester.longPress(find.byType(ImageTile).at(extra));
    await tester.pumpAndSettle();
    await press(tester, text.reviewKeep);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(
      <bool>[for (final tile in tiles()) tile.ticked],
      <bool>[for (final (i, ticked) in before.indexed) ticked && i != extra],
    );
    final kept = <Finding>[
      for (final f in await phone.findings(Shelf.copies, limit: 500))
        if (f.guards.contains(Guard.keptByUser)) f,
    ];
    expect(kept, hasLength(1));
    expect(kept.single.isBestCopy, isFalse);
  });

  test('"Why is this here?" always has an answer', () async {
    for (final locale in <Locale>[english, hindi, marathi]) {
      final words = await AppText.delegate.load(locale);
      final phone = Phone(count: 1200);
      await phone.scan().drain<void>();
      for (final shelf in Shelf.values) {
        for (final f in await phone.findings(shelf, limit: 1200)) {
          expect(words.why(f), isNotEmpty);
        }
      }
      final bare = Finding(
        item: MediaItem(
          id: 'x',
          source: MediaSource.other,
          bytes: 1,
          width: 0,
          height: 0,
          addedAt: DateTime(2026),
        ),
        shelf: Shelf.quotes,
        confidence: 40,
      );
      expect(words.why(bare), <String>[words.whyNotSure]);
    }
  });

  testWidgets('festivals are grouped by name and year', (tester) async {
    final phone = Phone(count: 1200);
    await start(tester, phone);
    await openShelf(tester, Shelf.festivals);
    final review = ReviewController(phone, Shelf.festivals);
    addTearDown(review.dispose);
    await review.load();
    expect(review.groups.length, 6);
    final first = review.groups.first;
    expect(find.text(text.festival(first.festivalKey)), findsOneWidget);
    expect(find.text(picked(review.tickedCount)), findsOneWidget);
    await tester.tap(button(text.reviewUntickAll).first);
    await tester.pumpAndSettle();
    expect(
      find.text(picked(review.tickedCount - first.items.length)),
      findsOneWidget,
    );
  });

  test('festival names', () async {
    final en = await AppText.delegate.load(english);
    final hi = await AppText.delegate.load(hindi);
    expect(en.festival('diwali-2026'), 'Diwali 2026');
    expect(hi.festival('diwali-2026'), 'दिवाली 2026');
    expect(en.festival('eid-al-fitr-2026'), 'Eid al-Fitr 2026');
    expect(en.festival('womens-day-2027'), "Women's Day 2027");
    expect(en.festival('something-new-2027'), 'Other festivals 2027');
    expect(en.festival(null), 'Other festivals');
  });

  test('copies of one image stand together, the best one first', () async {
    final phone = Phone(count: 1200);
    await phone.scan().drain<void>();
    final review = ReviewController(phone, Shelf.copies);
    addTearDown(review.dispose);
    await review.load();
    final seen = <String?>{};
    String? last;
    for (final f in review.groups.single.items) {
      if (f.copyGroup != last) expect(seen.add(f.copyGroup), isTrue);
      last = f.copyGroup;
    }
    expect(seen.length, greaterThan(1));
  });

  group('the bin', () {
    testWidgets('still knows its images after a restart', (tester) async {
      final phone = Phone();
      final notes = MemoryNotes();
      await start(tester, phone, notes: notes);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      final moved = (await phone.binState()).count;
      expect(moved, greaterThan(0));

      await tester.pumpWidget(const SizedBox());
      await start(tester, phone, notes: notes);
      await openBin(tester);
      expect(find.byType(ImageTile), findsWidgets);
      await press(tester, text.binRestoreAll);
      expect((await phone.binState()).count, 0);
      expect(
        find.text(text.binRestored(moved, text.number(moved))),
        findsOneWidget,
      );
      expect(find.text(text.binNothing), findsOneWidget);
      expect(await notes.read('moved_to_bin'), isNull);
    });

    testWidgets('brings back only the chosen images', (tester) async {
      final phone = Phone();
      await start(tester, phone);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      final moved = (await phone.binState()).count;
      await press(tester, text.backToShelves);
      await openBin(tester);
      await toImages(tester);
      await tester.tap(find.byType(ImageTile).at(0));
      await tester.tap(find.byType(ImageTile).at(1));
      await tester.pumpAndSettle();
      await press(tester, text.binRestoreSome(2, '2'));
      expect((await phone.binState()).count, moved - 2);
      expect(find.text(text.binRestoreAll), findsOneWidget);
    });

    testWidgets('shows no pictures when its list may be out of date', (
      tester,
    ) async {
      final phone = Phone();
      await start(tester, phone);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      await press(tester, text.backToShelves);
      final gone = await phone.findings(Shelf.quotes, limit: 1);
      // Moved without the app, so the count and the list differ.
      await phone.moveToBin(<String>[gone.single.item.id]);
      await openBin(tester);
      expect(find.byType(ImageTile), findsNothing);
      expect(find.text(text.binRestoreAll), findsOneWidget);
    });

    testWidgets('an iPhone shows steps instead of buttons', (tester) async {
      final phone = Phone();
      await start(tester, phone);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);

      void steps() {
        expect(find.text(text.binStepsEmptyTitle), findsOneWidget);
        expect(find.text(text.binStepsRestoreTitle), findsOneWidget);
        expect(find.text(text.binStepDelete), findsOneWidget);
        expect(find.text(text.binStepRecover), findsOneWidget);
        expect(find.text(text.binEmptyNow), findsNothing);
        expect(find.text(text.binRestoreAll), findsNothing);
      }

      steps();
      await press(tester, text.backToShelves);
      await openBin(tester);
      steps();
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('when something goes wrong', () {
    testWidgets('images that could not be moved are counted', (tester) async {
      final phone = Phone();
      await start(tester, phone);
      final items = await phone.findings(Shelf.goodMorning, limit: 500);
      phone.stuck = <String>{items[0].item.id, items[1].item.id};
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      expect(find.text(text.someFailed(2, '2')), findsOneWidget);
      expect((await phone.binState()).count, items.length - 2);
    });

    testWidgets('images that could not be brought back stay listed', (
      tester,
    ) async {
      final phone = Phone();
      await start(tester, phone);
      final items = await phone.findings(Shelf.goodMorning, limit: 500);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      await press(tester, text.backToShelves);
      await openBin(tester);
      phone.stuck = <String>{items[0].item.id};
      await press(tester, text.binRestoreAll);
      expect(find.textContaining(text.binNotRestored(1, '1')), findsOneWidget);
      expect(find.byType(ImageTile), findsOneWidget);
    });

    testWidgets('a phone that does not answer moves and frees nothing', (
      tester,
    ) async {
      final phone = Phone();
      await start(tester, phone);
      phone.broken = true;
      await openShelf(tester, Shelf.goodMorning);
      expect(find.text(text.scanFailed), findsOneWidget);
      phone.broken = false;
      await press(tester, text.tryAgain);
      expect(find.byType(ImageTile), findsWidgets);

      phone.broken = true;
      await move(tester);
      expect(find.text(text.doneTitle), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      phone.broken = false;
      expect((await phone.binState()).count, 0);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await move(tester);
      phone.broken = true;
      await press(tester, text.binEmptyNow);
      expect(find.text(text.binFailed), findsOneWidget);
      expect(freed.stringMatch(allWords(tester)), isNull);
      phone.broken = false;
      await press(tester, text.tryAgain);
      expect(find.text(text.binEmptyNow), findsOneWidget);
    });
  });

  group('when the phone does not say what it moved', () {
    for (final (name, throws) in [('no answer', false), ('an error', true)]) {
      testWidgets('$name: images moved later can be brought back', (
        tester,
      ) async {
        final phone = Phone();
        final notes = MemoryNotes();
        await start(tester, phone, notes: notes);
        await openShelf(tester, Shelf.goodMorning);
        final ids = <String>[
          for (final f in await phone.findings(Shelf.goodMorning, limit: 500))
            if (f.tickedInAdvance) f.item.id,
        ];
        final count = ids.length;
        throws ? phone.moveFails = true : phone.silent = true;
        await move(tester);
        expect(
          find.text(text.someFailed(count, text.number(count))),
          findsOneWidget,
        );
        expect(find.text(text.doneTitle), findsNothing);
        phone
          ..moveFails = false
          ..silent = false
          .._openQuestion = ids;

        // The bin is still empty here, and that must not lose the list.
        await tester.pumpWidget(const SizedBox());
        await start(tester, phone, notes: notes);
        await openBin(tester);
        expect(find.text(text.binNothing), findsOneWidget);
        expect(find.text(text.binUnconfirmed), findsNothing);

        await phone.allowLater();
        await tester.pumpWidget(const SizedBox());
        await start(tester, phone, notes: notes);
        await openBin(tester);
        expect(find.text(text.binUnconfirmed), findsOneWidget);
        await toImages(tester);
        await press(tester, text.binRestoreAll);
        expect((await phone.binState()).count, 0);
        expect(await notes.read('asked_to_move'), isNull);
      });
    }

    testWidgets('the app was closed while the phone asked', (tester) async {
      final notes = MemoryNotes();
      final log = BinLog(notes);
      await log.asking(<String>['a', 'b']);
      // The answer never came. After a new start both are still known.
      expect(await BinLog(notes).unconfirmed(), <String>['a', 'b']);
      await BinLog(notes).answered(moved: <String>['a'], notMoved: <String>[]);
      expect(await BinLog(notes).ids(), <String>['a']);
      expect(await BinLog(notes).unconfirmed(), <String>['b']);
    });

    test('videos are still known as videos', () async {
      final notes = MemoryNotes();
      await BinLog(notes).asking(<String>['a', 'b', 'c'], videos: true);
      expect(await BinLog(notes).videoIds(), <String>{'a', 'b', 'c'});
      await BinLog(notes).answered(moved: <String>['a'], notMoved: ['b']);
      expect(await BinLog(notes).videoIds(), <String>{'a', 'c'});
      await BinLog(notes).binIsEmpty();
      expect(await BinLog(notes).videoIds(), <String>{'c'});
    });

    testWidgets('a no from the person leaves nothing open', (tester) async {
      final phone = Phone()..personSaysNo = true;
      final notes = MemoryNotes();
      await start(tester, phone, notes: notes);
      await openShelf(tester, Shelf.goodMorning);
      await move(tester);
      expect(find.text(text.moveCancelled), findsOneWidget);
      expect(await notes.read('asked_to_move'), isNull);
    });
  });

  testWidgets('an image that was brought back is not ticked again', (
    tester,
  ) async {
    final phone = Phone();
    final notes = MemoryNotes();
    await start(tester, phone, notes: notes);
    await openShelf(tester, Shelf.goodMorning);
    await move(tester);
    await press(tester, text.backToShelves);
    await openBin(tester);
    await toImages(tester);
    await tester.tap(find.byType(ImageTile).first);
    await tester.pumpAndSettle();
    await press(tester, text.binRestoreSome(1, '1'));

    final review = ReviewController(
      phone,
      Shelf.goodMorning,
      binLog: BinLog(notes),
    );
    addTearDown(review.dispose);
    await review.load();
    final back = review.groups.single.items.singleWhere(
      (f) => f.tickedInAdvance,
    );
    expect(review.tickedCount, 0);
    review.tickPicks(review.groups.single);
    expect(review.tickedCount, 0);
    // Their own tap still works.
    review.toggle(back.item.id);
    expect(review.tickedIds, <String>[back.item.id]);

    // The screen does the same.
    await tester.pumpWidget(const SizedBox());
    await start(tester, phone, notes: notes);
    await openShelf(tester, Shelf.goodMorning);
    expect(
      tester.widgetList<ImageTile>(find.byType(ImageTile)).any((t) => t.ticked),
      isFalse,
    );
  });

  testWidgets('the Pro card shows once, after the first clean', (tester) async {
    final phone = Phone();
    final notes = MemoryNotes();
    await start(tester, phone, notes: notes, store: FakeStore());
    await openShelf(tester, Shelf.goodMorning);
    await move(tester);
    expect(
      find.text(text.doneProTitle(text.number(OneMove.free))),
      findsOneWidget,
    );
    await press(tester, text.doneMore);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openShelf(tester, Shelf.copies);
    await move(tester);
    await moveUntilDone(tester, text);
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(
      find.text(text.doneProTitle(text.number(OneMove.free))),
      findsNothing,
    );
  });

  testWidgets('a person with Pro never sees the Pro card', (tester) async {
    await start(tester, Phone(), store: FakeStore(start: ProStatus.pro));
    await openShelf(tester, Shelf.goodMorning);
    await move(tester);
    expect(find.text(text.doneTitle), findsOneWidget);
    expect(
      find.text(text.doneProTitle(text.number(OneMove.free))),
      findsNothing,
    );
  });

  for (final locale in <Locale>[english, hindi, marathi]) {
    testWidgets('twice the text size fits, ${locale.languageCode}', (
      tester,
    ) async {
      await start(tester, Phone(), locale: locale, textScale: 2);
      await openShelf(tester, Shelf.goodMorning);
      await toImages(tester);
      await tester.longPress(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      expect(find.byType(CloseButton), findsOneWidget);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await move(tester);
      expect(find.text(text.doneTitle), findsOneWidget);
      await press(tester, text.backToShelves);
      await openBin(tester);
      expect(tester.takeException(), isNull);
    }, variant: bothPhones);
  }
}

/// 10,000 good-morning images, and a note of which ones the app asked for.
class _ManyImages extends Phone {
  _ManyImages() : super(count: 1);

  final Set<String> asked = <String>{};

  static final List<Finding> _many = List<Finding>.generate(
    10000,
    (i) => Finding(
      item: MediaItem(
        id: 'many-$i',
        source: MediaSource.whatsapp,
        bytes: 100000,
        width: 1080,
        height: 1080,
        addedAt: DateTime(2026, 12, 23).subtract(Duration(minutes: i)),
      ),
      shelf: Shelf.goodMorning,
      confidence: 95,
      reasons: const <Reason>[Reason.greetingText],
    ),
  );

  @override
  Future<List<ShelfSummary>> shelves() async => <ShelfSummary>[
    const ShelfSummary(
      shelf: Shelf.goodMorning,
      count: 10000,
      bytes: 1000000000,
      tickedCount: 10000,
      tickedBytes: 1000000000,
      coverIds: <String>['many-0'],
    ),
  ];

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => _many.skip(offset).take(limit).toList();

  @override
  Future<Uint8List?> thumbnail(String id, {int size = 256}) {
    asked.add(id);
    return super.thumbnail(id, size: size);
  }
}
