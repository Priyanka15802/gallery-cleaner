// The search can take a tick back while the shelf is open (C36).

import 'package:app/l10n/app_text.dart';
import 'package:app/src/app.dart';
import 'package:app/src/app_scope.dart';
import 'package:app/src/pretend_gallery.dart';
import 'package:app/src/screens/review_screen.dart';
import 'package:app/src/state/review_controller.dart';
import 'package:app/src/words.dart';
import 'package:contracts/contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

import 'support/move.dart';

/// The pretend engine, which can take images off their shelf.
class _Phone extends PretendGallery {
  _Phone()
    : super(count: 300, tick: Duration.zero, startAccess: PhotoAccess.full);

  final Set<String> withdrawn = <String>{};
  final List<String> asked = <String>[];
  bool fails = false;

  List<Finding> _left(List<Finding> found) {
    if (fails) throw Exception('No answer');
    return <Finding>[
      for (final f in found)
        if (!withdrawn.contains(f.item.id)) f,
    ];
  }

  @override
  Future<List<Finding>> findings(
    Shelf shelf, {
    int offset = 0,
    int limit = 120,
    String? festivalKey,
  }) async => _left(
    await super.findings(
      shelf,
      offset: offset,
      limit: limit,
      festivalKey: festivalKey,
    ),
  );

  @override
  Future<List<Finding>> screenshots({int offset = 0, int limit = 120}) async =>
      _left(await super.screenshots(offset: offset, limit: limit));

  @override
  Future<BinResult> moveToBin(List<String> ids) {
    asked.addAll(ids);
    return super.moveToBin(ids);
  }
}

void main() {
  group('Reading the ticks again', () {
    late _Phone phone;

    setUp(() async {
      phone = _Phone();
      await phone.scan().drain<void>();
    });

    Future<ReviewController> open() async {
      final review = ReviewController(phone, Shelf.goodMorning);
      addTearDown(review.dispose);
      await review.load();
      expect(review.tickedCount, greaterThan(3));
      return review;
    }

    test('takes away what the engine took back, with its size', () async {
      final review = await open();
      final gone = review.groups.first.items.first.item;
      final (count, bytes) = (review.tickedCount, review.tickedBytes);
      phone.withdrawn.add(gone.id);

      await review.checkTicks();

      expect(review.isTicked(gone.id), isFalse);
      expect(review.tickedCount, count - 1);
      expect(review.tickedBytes, bytes - gone.bytes);
      // It stays in its place, so that nothing moves under a finger.
      expect(review.groups.first.items.first.item.id, gone.id);
      // The button for many leaves it out, and its own tap still ticks it.
      review.tickPicks(review.groups.first);
      expect(review.isTicked(gone.id), isFalse);
      review.toggle(gone.id);
      expect(review.isTicked(gone.id), isTrue);
    });

    test('leaves a tick that the person made', () async {
      final review = await open();
      final id = review.tickedIds.first;
      review
        ..toggle(id)
        ..toggle(id);
      phone.withdrawn.add(id);

      await review.checkTicks();

      expect(review.isTicked(id), isTrue);
    });

    test('never adds a tick', () async {
      final review = await open();
      final [untapped, taken, ...] = review.tickedIds;
      review.toggle(untapped);
      phone.withdrawn.add(taken);
      await review.checkTicks();
      phone.withdrawn.clear();

      await review.checkTicks();

      expect(review.isTicked(untapped), isFalse);
      expect(review.isTicked(taken), isFalse);
    });

    test('changes nothing when the engine cannot answer', () async {
      final review = await open();
      final before = review.tickedIds;
      phone.fails = true;

      await expectLater(review.checkTicks(), throwsException);

      expect(review.tickedIds, before);
    });

    test('takes back a screenshot that was ticked with its year, and leaves '
        'the others', () async {
      final review = ReviewController.screenshots(phone, phone);
      addTearDown(review.dispose);
      await review.load();
      final year = review.groups.firstWhere((g) => g.items.length > 2);
      review.tickWhole(year);
      final count = review.tickedCount;
      final [paper, tapped, ...] = year.items.map((f) => f.item.id).toList();
      review
        ..toggle(tapped)
        ..toggle(tapped);
      phone.withdrawn.addAll(<String>[paper, tapped]);

      await review.checkTicks();

      expect(review.isTicked(paper), isFalse);
      expect(review.isTicked(tapped), isTrue);
      expect(review.tickedCount, count - 1);
      expect(review.canTickWhole(year), isFalse);
    });
  });

  group('On the screen', () {
    late AppText text;
    late _Phone phone;
    late List<String> ticked;

    Future<void> openShelf(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      text = await AppText.delegate.load(const Locale('en'));
      phone = _Phone();
      await tester.pumpWidget(
        GalleryApp(
          engine: phone,
          store: FakeStore(start: ProStatus.pro),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.welcomeButton));
      await tester.pumpAndSettle();
      final tile = find.widgetWithText(
        ShelfTile,
        text.shelf(Shelf.goodMorning),
      );
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      ticked = <String>[
        for (final f in await phone.findings(Shelf.goodMorning, limit: 10000))
          if (f.tickedInAdvance) f.item.id,
      ];
      expect(ticked.length, greaterThan(3));
    }

    Finder count(int n) => find.text(text.reviewPicked(n, text.number(n)));

    Future<void> pressMove(WidgetTester tester) async {
      await tester.tap(moveButton(text).last);
      await tester.pumpAndSettle();
    }

    testWidgets('the tick goes as soon as the search moves on', (tester) async {
      await openShelf(tester);
      expect(count(ticked.length), findsOneWidget);
      phone.withdrawn.add(ticked.first);
      AppScope.of(tester.element(find.byType(ReviewScreen))).scan.start();
      await tester.pumpAndSettle();
      expect(count(ticked.length - 1), findsOneWidget);
    });

    testWidgets('the question counts only what still holds, and what is taken '
        'back while it is open stays too', (tester) async {
      await openShelf(tester);
      phone.withdrawn.add(ticked[0]);
      await pressMove(tester);
      final left = ticked.length - 1;
      expect(
        find.text(text.confirmTitle(left, text.number(left))),
        findsOneWidget,
      );
      phone.withdrawn.add(ticked[1]);
      await pressMove(tester);
      expect(phone.asked.toSet(), ticked.skip(2).toSet());
    });

    testWidgets('nothing moves when the engine cannot say what holds', (
      tester,
    ) async {
      await openShelf(tester);
      phone.fails = true;
      await pressMove(tester);
      expect(find.text(text.moveCancelled), findsOneWidget);
      expect(phone.asked, isEmpty);
    });

    testWidgets('nothing is asked when no tick is left', (tester) async {
      await openShelf(tester);
      phone.withdrawn.addAll(ticked);
      await pressMove(tester);
      expect(find.text(text.moveCancelled), findsOneWidget);
      expect(phone.asked, isEmpty);
    });

    testWidgets('undoing "Always keep" does not bring back a tick that the '
        'search took away', (tester) async {
      await openShelf(tester);
      await tester.longPress(find.byType(ImageTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.reviewKeep));
      await tester.pumpAndSettle();
      phone.withdrawn.addAll(ticked);
      AppScope.of(
        tester.element(find.byType(ReviewScreen, skipOffstage: false)),
      ).scan.start();
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(KitButton, text.swipeUndo));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(KitButton, text.reviewTickOne),
        findsOneWidget,
      );
    });
  });
}
